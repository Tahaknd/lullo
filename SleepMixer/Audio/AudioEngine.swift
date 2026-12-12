import AVFoundation
import MediaPlayer
import Observation

@MainActor @Observable
final class AudioEngine {
    private(set) var mix = MixState()
    private(set) var isPlaying = false
    var lastError: String?

    private let engine = AVAudioEngine()
    private let catalog: SoundCatalog
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!
    private var nodes: [String: AVAudioNode] = [:]
    private var masterMultiplier: Float = 1

    init(catalog: SoundCatalog) {
        self.catalog = catalog
        engine.mainMixerNode.outputVolume = 1
        observeSession()
        setupRemoteCommands()
    }

    // MARK: Katmanlar

    func toggle(_ id: String) {
        if mix.contains(id) {
            mix.toggle(id)
            removeNode(id)
        } else {
            mix.toggle(id)
            addNode(id)
            if !isPlaying { play() }
        }
        if mix.layers.isEmpty { pause() }
        updateNowPlaying()
    }

    func setVolume(_ v: Float, for id: String) {
        mix.setVolume(v, for: id)
        applyVolume(id)
    }

    func load(_ layers: [MixLayer]) {
        nodes.keys.forEach(removeNode)
        mix.load(layers.filter { catalog.sound(id: $0.soundId) != nil })
        mix.layers.forEach { addNode($0.soundId) }
        play()
    }

    func stopAll() {
        nodes.keys.forEach(removeNode)
        mix.clear()
        pause()
    }

    /// Zamanlayıcı fade'i için tüm katmanlara uygulanan çarpan
    func setMasterMultiplier(_ m: Float) {
        guard m != masterMultiplier else { return }
        masterMultiplier = m
        mix.layers.forEach { applyVolume($0.soundId) }
    }

    // MARK: Oynatma

    func play() {
        guard !mix.layers.isEmpty else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            if !engine.isRunning { try engine.start() }
            nodes.values.compactMap { $0 as? AVAudioPlayerNode }.forEach { $0.play() }
            isPlaying = true
        } catch {
            // Bir kez yeniden dene
            do {
                try engine.start()
                nodes.values.compactMap { $0 as? AVAudioPlayerNode }.forEach { $0.play() }
                isPlaying = true
            } catch { lastError = String(localized: "error.audio_start") }
        }
        updateNowPlaying()
    }

    func pause() {
        engine.pause()
        isPlaying = false
        updateNowPlaying()
    }

    func togglePlayPause() { isPlaying ? pause() : play() }

    // MARK: Düğümler

    private func addNode(_ id: String) {
        guard let sound = catalog.sound(id: id), nodes[id] == nil else { return }
        switch sound.source {
        case .generated(let type):
            let node = GeneratorSourceNode.make(type, format: format)
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            nodes[id] = node
        case .file(let name):
            let base = (name as NSString).deletingPathExtension
            guard let url = Bundle.main.url(forResource: base, withExtension: "m4a"),
                  let file = try? AVAudioFile(forReading: url),
                  let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat,
                                                frameCapacity: AVAudioFrameCount(file.length)),
                  (try? file.read(into: buffer)) != nil else {
                // Dosya yoksa katmanı sessizce düşür, çökme
                mix.toggle(id)
                return
            }
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: file.processingFormat)
            player.scheduleBuffer(buffer, at: nil, options: .loops)
            if isPlaying { player.play() }
            nodes[id] = player
        }
        // Tık sesini önlemek için sıfırdan yükselt
        (nodes[id] as? AVAudioMixing)?.volume = 0
        ramp(id, to: (mix.volume(for: id) ?? MixState.defaultVolume) * masterMultiplier)
    }

    private func removeNode(_ id: String) {
        guard let node = nodes.removeValue(forKey: id) else { return }
        (node as? AVAudioPlayerNode)?.stop()
        engine.detach(node)
    }

    private func applyVolume(_ id: String) {
        (nodes[id] as? AVAudioMixing)?.volume = (mix.volume(for: id) ?? 0) * masterMultiplier
    }

    /// ~300 ms'de hedefe yükselen basit ses rampası
    private func ramp(_ id: String, to target: Float) {
        Task { @MainActor in
            for step in 1...15 {
                (nodes[id] as? AVAudioMixing)?.volume = target * Float(step) / 15
                try? await Task.sleep(for: .milliseconds(20))
            }
        }
    }

    // MARK: Oturum olayları

    private func observeSession() {
        let nc = NotificationCenter.default
        nc.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            let optRaw = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            MainActor.assumeIsolated {
                switch type {
                case .began: self?.pause()
                case .ended:
                    if AVAudioSession.InterruptionOptions(rawValue: optRaw).contains(.shouldResume) { self?.play() }
                @unknown default: break
                }
            }
        }
        nc.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] note in
            guard let raw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  AVAudioSession.RouteChangeReason(rawValue: raw) == .oldDeviceUnavailable else { return }
            MainActor.assumeIsolated { self?.pause() }
        }
    }

    // MARK: Kilit ekranı

    private func setupRemoteCommands() {
        let cc = MPRemoteCommandCenter.shared()
        // Komutlar ana thread'de gelir
        cc.playCommand.addTarget { [weak self] _ in
            MainActor.assumeIsolated { self?.play() }; return .success
        }
        cc.pauseCommand.addTarget { [weak self] _ in
            MainActor.assumeIsolated { self?.pause() }; return .success
        }
        cc.togglePlayPauseCommand.addTarget { [weak self] _ in
            MainActor.assumeIsolated { self?.togglePlayPause() }; return .success
        }
    }

    var nowPlayingTitle = String(localized: "nowplaying.custom_mix")

    func updateNowPlaying() {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = mix.layers.isEmpty ? nil : [
            MPMediaItemPropertyTitle: nowPlayingTitle,
            MPMediaItemPropertyArtist: "SleepMixer",
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
    }
}
