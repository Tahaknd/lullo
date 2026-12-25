import Foundation
import Observation
import UIKit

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

    /// Kilitli bir sesin ya da hazır karışımın ücretsiz ön dinlemesi: önce duysun, sonra paywall.
    struct Preview: Equatable { let subject: PaywallSubject; let endsAt: Date }
    private(set) var preview: Preview?
    var previewDuration: Duration = .seconds(30)
    /// Her kilitli içerik oturum başına bir kez dinletilir; tekrar dokununca doğrudan paywall.
    private var previewedIds: Set<String> = []
    private var previewTask: Task<Void, Never>?

    /// Paywall'ı açtıran ses / karışım: başlıkta adı geçer, satın alınca kaldığı yerden çalar.
    private(set) var paywallSubject: PaywallSubject?

    // Onboarding'den sonraki ilk teklif: kullanıcı önce bir süre dinler.
    private let defaults: UserDefaults
    private static let welcomeKey = "welcomeOfferPendingSince"
    private static let goalKey = "onboardingGoal"
    var welcomeDelay: Duration = .seconds(60)
    private var welcomeTask: Task<Void, Never>?
    /// Ekranda zaten bir sayfa / uyarı varsa teklif bekler (üst üste sunum yapılamaz).
    var isPresentingModal: @MainActor () -> Bool = {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows).contains { $0.rootViewController?.presentedViewController != nil }
    }

    /// Onboarding'de seçilen ana hedef; paywall başlığını belirler.
    var primaryGoal: Goal { defaults.string(forKey: Self.goalKey).flatMap(Goal.init(rawValue:)) ?? .sleep }

    func showPaywall(_ context: PaywallContext, subject: PaywallSubject? = nil) {
        guard paywallContext == nil else { return }   // açık paywall'ı yeniden sunma
        defaults.removeObject(forKey: Self.welcomeKey)   // teklifi gördü; hoş geldin teklifi ayrıca çıkmasın
        paywallSubject = subject
        paywallContext = context
    }

    /// Paywall'ı sunan ekranların onDismiss'inden çağrılır.
    func paywallDismissed() {
        guard let context = shownPaywall else { return }
        if !paywallConverted { Analytics.track(.paywallClosed, ["context": context.rawValue]) }
        shownPaywall = nil
    }

    init(entitlements: any EntitlementService, reviews: ReviewPrompter = ReviewPrompter(),
         defaults: UserDefaults = .standard) {
        self.reviews = reviews
        self.defaults = defaults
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

    // MARK: Onboarding ve ilk teklif

    /// Onboarding bitti: karışım çalmaya devam eder, teklif `welcomeDelay` kadar dinledikten sonra gelir.
    func finishOnboarding(goals: Set<Goal>) {
        defaults.set(OnboardingRecommender.primaryGoal(for: goals).rawValue, forKey: Self.goalKey)
        guard !entitlements.isPremium else { return }
        defaults.set(Date.now.timeIntervalSince1970, forKey: Self.welcomeKey)
        startWelcomeCountdown()
    }

    /// Uygulama öndeyken çalışır; arka planda (ekran kilitli dinlerken) teklif açılmaz, dönüşte açılır.
    func startWelcomeCountdown() {
        welcomeTask?.cancel()
        guard defaults.object(forKey: Self.welcomeKey) != nil else { return }
        welcomeTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let wait = self.welcomeWait else { return }
                if wait > 0 {
                    try? await Task.sleep(for: .seconds(wait))
                } else if self.preview != nil || self.paywallContext != nil || self.isPresentingModal() {
                    try? await Task.sleep(for: .seconds(2))
                } else {
                    self.showPaywall(.onboarding)
                    return
                }
            }
        }
    }

    func stopWelcomeCountdown() { welcomeTask?.cancel(); welcomeTask = nil }

    /// Teklife kalan saniye; bekleyen teklif yoksa nil.
    private var welcomeWait: Double? {
        guard defaults.object(forKey: Self.welcomeKey) != nil else { return nil }
        if entitlements.isPremium { defaults.removeObject(forKey: Self.welcomeKey); return nil }
        return defaults.double(forKey: Self.welcomeKey) + welcomeDelay.inSeconds - Date.now.timeIntervalSince1970
    }

    // MARK: Çalma

    func tapSound(_ sound: Sound) {
        if audio.mix.contains(sound.id) {
            if preview?.subject == .sound(sound) { cancelPreview(); return }   // ön dinlemeyi kendisi kapattı
            audio.toggle(sound.id)
            Analytics.track(.soundToggled, ["sound_id": sound.id, "on": false, "layer_count": audio.mix.layers.count])
            return
        }
        if let ctx = entitlements.gate.checkPlay(isPremiumSound: sound.isPremium,
                                                 activeLayerCount: audio.mix.layers.count) {
            if ctx == .lockedSound { tapLocked(.sound(sound), fallback: ctx) } else { showPaywall(ctx) }
            return
        }
        audio.toggle(sound.id)
        Analytics.track(.soundToggled, ["sound_id": sound.id, "on": true, "layer_count": audio.mix.layers.count,
                                        "premium_sound": sound.isPremium])
    }

    func startTimer(minutes: Int?) {
        if let ctx = entitlements.gate.checkTimer(minutes: minutes) { showPaywall(ctx); return }
        if let minutes { timer.start(minutes: minutes) } else { timer.cancel() }
        Analytics.track(.timerStarted, ["minutes": minutes ?? 0])
    }

    func openPreset(_ preset: PresetMix) {
        if let ctx = entitlements.gate.checkPreset(isPremiumPreset: preset.isPremium) {
            tapLocked(.preset(preset), fallback: ctx)
            return
        }
        cancelPreview()
        audio.nowPlayingTitle = String(localized: preset.nameKey)
        audio.load(preset.layers)
        Analytics.track(.presetOpened, ["preset_id": preset.id, "premium_preset": preset.isPremium])
    }

    /// Kaydedilmiş bir karışım çalınmadan önce süren ön dinlemeyi bırakır.
    func loadSavedMix(_ layers: [MixLayer]) {
        cancelPreview()
        audio.load(layers)
    }

    /// Premium alındı: paywall'ı açtıran ses / karışım hemen çalsın.
    func playPurchasedSubject() {
        guard entitlements.isPremium, let subject = paywallSubject else { return }
        paywallSubject = nil
        cancelPreview()
        play(subject)
    }

    // MARK: Ön dinleme

    private func tapLocked(_ subject: PaywallSubject, fallback: PaywallContext) {
        cancelPreview()   // önceki ön dinlemenin sesi premium olarak çalmaya devam etmesin
        guard !previewedIds.contains(subject.id) else { showPaywall(fallback, subject: subject); return }
        previewedIds.insert(subject.id)
        play(subject)
        preview = Preview(subject: subject, endsAt: .now.addingTimeInterval(previewDuration.inSeconds))
        Analytics.track(.presetPreviewStarted, subject.analytics)
        let duration = previewDuration
        previewTask = Task { [weak self] in
            try? await Task.sleep(for: duration)
            guard !Task.isCancelled else { return }
            self?.finishPreview()
        }
    }

    private func play(_ subject: PaywallSubject) {
        switch subject {
        case .sound(let sound):
            if !audio.mix.contains(sound.id) { audio.toggle(sound.id) }
        case .preset(let preset):
            audio.nowPlayingTitle = String(localized: preset.nameKey)
            audio.load(preset.layers)
        }
    }

    /// Süre doldu: premium alınmadıysa ön dinlenen sesi durdur ve paywall'ı aç.
    func finishPreview() {
        guard let current = preview else { return }
        let converted = entitlements.isPremium
        Analytics.track(.presetPreviewEnded, current.subject.analytics.merging(["converted": converted]) { a, _ in a })
        cancelPreview()
        guard !converted else { return }
        showPaywall(current.subject.previewContext, subject: current.subject)
    }

    /// Ön dinlemeyi bitirir. Premium alınmadıysa yalnızca ön dinlenen içerik susar;
    /// tek ses dinleniyorsa kullanıcının kendi karışımı çalmaya devam eder.
    private func cancelPreview() {
        guard let current = preview else { return }
        previewTask?.cancel(); previewTask = nil
        preview = nil
        guard !entitlements.isPremium else { return }
        switch current.subject {
        case .sound(let sound):
            if audio.mix.contains(sound.id) { audio.toggle(sound.id) }
        case .preset:
            audio.stopAll()
        }
        if audio.mix.layers.isEmpty { timer.cancel() }
    }
}

extension Duration {
    var inSeconds: Double { Double(components.seconds) + Double(components.attoseconds) / 1e18 }
}
