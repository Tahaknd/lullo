import Foundation
import Observation

@MainActor @Observable
final class AppModel {
    let catalog: SoundCatalog
    let audio: AudioEngine
    let timer = SleepTimer()
    let entitlements: any EntitlementService
    var paywallContext: PaywallContext?
    /// Son açılan paywall; kapanınca (her yoldan) analitiğe "kapattı mı, aldı mı" yazmak için.
    var shownPaywall: PaywallContext?
    var paywallConverted = false
    let reviews: ReviewPrompter
    /// RootView bunu görünce sistemin puan penceresini açar ve sıfırlar.
    var reviewRequested = false

    /// Kilitli hazır karışımın ücretsiz ön dinlemesi: önce duysun, sonra paywall.
    struct PresetPreview: Equatable { let presetId: String; let endsAt: Date }
    private(set) var preview: PresetPreview?
    var previewDuration: Duration = .seconds(30)
    /// Her kilitli karışım oturum başına bir kez dinletilir; tekrar dokununca doğrudan paywall.
    private var previewedPresetIds: Set<String> = []
    private var previewTask: Task<Void, Never>?

    /// Paywall'ı sunan ekranların onDismiss'inden çağrılır.
    func paywallDismissed() {
        guard let context = shownPaywall else { return }
        if !paywallConverted { Analytics.track(.paywallClosed, ["context": context.rawValue]) }
        shownPaywall = nil
    }

    init(entitlements: any EntitlementService, reviews: ReviewPrompter = ReviewPrompter()) {
        self.reviews = reviews
        let catalog = (try? SoundCatalog.bundled()) ?? SoundCatalog(sounds: [])
        self.catalog = catalog
        self.entitlements = entitlements
        audio = AudioEngine(catalog: catalog)
        timer.onFade = { [weak self] m in self?.audio.setMasterMultiplier(m) }
        timer.onFinish = { [weak self] in
            self?.audio.pause()
            self?.reviews.recordPositiveMoment()   // gece bitti; sabah uygulama açılınca sorulabilir
        }
    }

    /// Kullanıcı bir miksi kaydetti: olumlu an, üstelik uyanık. Uygunsa hemen sor.
    func mixSaved(layerCount: Int) {
        Analytics.track(.mixSaved, ["layer_count": layerCount])
        reviews.recordPositiveMoment()
        requestReviewIfDue()
    }

    /// Paywall açıkken veya mağaza görüntüsü çekilirken asla sorma.
    func requestReviewIfDue() {
        guard ScreenshotScene.current == nil, paywallContext == nil, !reviewRequested else { return }
        guard reviews.consumeIfDue() else { return }
        reviewRequested = true
        Analytics.track(.reviewPrompted)
    }

    func tapSound(_ sound: Sound) {
        if audio.mix.contains(sound.id) {
            audio.toggle(sound.id)
            Analytics.track(.soundToggled, ["sound_id": sound.id, "on": false, "layer_count": audio.mix.layers.count])
            return
        }
        if let ctx = entitlements.gate.checkPlay(isPremiumSound: sound.isPremium,
                                                 activeLayerCount: audio.mix.layers.count) {
            paywallContext = ctx; return
        }
        audio.toggle(sound.id)
        Analytics.track(.soundToggled, ["sound_id": sound.id, "on": true, "layer_count": audio.mix.layers.count,
                                        "premium_sound": sound.isPremium])
    }

    func startTimer(minutes: Int?) {
        if let ctx = entitlements.gate.checkTimer(minutes: minutes) { paywallContext = ctx; return }
        if let minutes { timer.start(minutes: minutes) } else { timer.cancel() }
        Analytics.track(.timerStarted, ["minutes": minutes ?? 0])
    }

    func openPreset(_ preset: PresetMix) {
        cancelPreview()
        if let ctx = entitlements.gate.checkPreset(isPremiumPreset: preset.isPremium) {
            guard !previewedPresetIds.contains(preset.id) else { paywallContext = ctx; return }
            startPreview(preset)
            return
        }
        audio.nowPlayingTitle = String(localized: preset.nameKey)
        audio.load(preset.layers)
        Analytics.track(.presetOpened, ["preset_id": preset.id, "premium_preset": preset.isPremium])
    }

    /// Kaydedilmiş bir karışım çalınmadan önce süren ön dinlemeyi bırakır.
    func loadSavedMix(_ layers: [MixLayer]) {
        cancelPreview()
        audio.load(layers)
    }

    private func startPreview(_ preset: PresetMix) {
        previewedPresetIds.insert(preset.id)
        audio.nowPlayingTitle = String(localized: preset.nameKey)
        audio.load(preset.layers)
        preview = PresetPreview(presetId: preset.id, endsAt: .now.addingTimeInterval(
            Double(previewDuration.components.seconds) + Double(previewDuration.components.attoseconds) / 1e18))
        Analytics.track(.presetPreviewStarted, ["preset_id": preset.id])
        let duration = previewDuration
        previewTask = Task { [weak self] in
            try? await Task.sleep(for: duration)
            guard !Task.isCancelled else { return }
            self?.finishPreview()
        }
    }

    /// Süre doldu: premium alınmadıysa sesi durdur ve paywall'ı aç.
    func finishPreview() {
        guard let current = preview else { return }
        previewTask?.cancel(); previewTask = nil
        preview = nil
        let converted = entitlements.isPremium
        Analytics.track(.presetPreviewEnded, ["preset_id": current.presetId, "converted": converted])
        guard !converted else { return }
        audio.stopAll()
        timer.cancel()
        if paywallContext == nil { paywallContext = .presetPreview }   // açık paywall'ı yeniden sunma
    }

    private func cancelPreview() {
        guard preview != nil else { return }
        previewTask?.cancel(); previewTask = nil
        preview = nil
    }
}
