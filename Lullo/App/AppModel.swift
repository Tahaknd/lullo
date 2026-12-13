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

    /// Paywall'ı sunan ekranların onDismiss'inden çağrılır.
    func paywallDismissed() {
        guard let context = shownPaywall else { return }
        if !paywallConverted { Analytics.track(.paywallClosed, ["context": context.rawValue]) }
        shownPaywall = nil
    }

    init(entitlements: any EntitlementService) {
        let catalog = (try? SoundCatalog.bundled()) ?? SoundCatalog(sounds: [])
        self.catalog = catalog
        self.entitlements = entitlements
        audio = AudioEngine(catalog: catalog)
        timer.onFade = { [weak self] m in self?.audio.setMasterMultiplier(m) }
        timer.onFinish = { [weak self] in self?.audio.pause() }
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
        if let ctx = entitlements.gate.checkPreset(isPremiumPreset: preset.isPremium) { paywallContext = ctx; return }
        audio.nowPlayingTitle = String(localized: preset.nameKey)
        audio.load(preset.layers)
        Analytics.track(.presetOpened, ["preset_id": preset.id, "premium_preset": preset.isPremium])
    }
}
