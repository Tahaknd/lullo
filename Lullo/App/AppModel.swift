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
        if let ctx = entitlements.gate.checkPreset(isPremiumPreset: preset.isPremium) { paywallContext = ctx; return }
        audio.nowPlayingTitle = String(localized: preset.nameKey)
        audio.load(preset.layers)
        Analytics.track(.presetOpened, ["preset_id": preset.id, "premium_preset": preset.isPremium])
    }
}
