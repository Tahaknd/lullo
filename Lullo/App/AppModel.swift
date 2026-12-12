import Foundation
import Observation

@MainActor @Observable
final class AppModel {
    let catalog: SoundCatalog
    let audio: AudioEngine
    let timer = SleepTimer()
    let entitlements: any EntitlementService
    var paywallContext: PaywallContext?

    init(entitlements: any EntitlementService) {
        let catalog = (try? SoundCatalog.bundled()) ?? SoundCatalog(sounds: [])
        self.catalog = catalog
        self.entitlements = entitlements
        audio = AudioEngine(catalog: catalog)
        timer.onFade = { [weak self] m in self?.audio.setMasterMultiplier(m) }
        timer.onFinish = { [weak self] in self?.audio.pause() }
    }

    func tapSound(_ sound: Sound) {
        if audio.mix.contains(sound.id) { audio.toggle(sound.id); return }
        if let ctx = entitlements.gate.checkPlay(isPremiumSound: sound.isPremium,
                                                 activeLayerCount: audio.mix.layers.count) {
            paywallContext = ctx; return
        }
        audio.toggle(sound.id)
    }

    func startTimer(minutes: Int?) {
        if let ctx = entitlements.gate.checkTimer(minutes: minutes) { paywallContext = ctx; return }
        if let minutes { timer.start(minutes: minutes) } else { timer.cancel() }
    }

    func openPreset(_ preset: PresetMix) {
        if let ctx = entitlements.gate.checkPreset(isPremiumPreset: preset.isPremium) { paywallContext = ctx; return }
        audio.nowPlayingTitle = String(localized: preset.nameKey)
        audio.load(preset.layers)
    }
}
