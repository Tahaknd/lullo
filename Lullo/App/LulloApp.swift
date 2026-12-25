import SwiftUI
import SwiftData

@main
struct LulloApp: App {
    @State private var model = AppModel(entitlements: Self.makeEntitlements())

    private static func makeEntitlements() -> any EntitlementService {
        #if DEBUG
        // App Store ekran görüntüleri için: -LulloScreenshots YES ile premium açık başlar.
        if UserDefaults.standard.bool(forKey: "LulloScreenshots") {
            return MockEntitlementService(isPremium: true)
        }
        #endif
        let service = RevenueCatEntitlementService()
        Analytics.configure()   // RevenueCat'ten sonra: PostHog kimliğini RevenueCat'e iletir
        return service
    }
    @AppStorage("onboardingDone") private var onboardingDone = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if onboardingDone { RootView() } else { OnboardingFlow() }
            }
            .environment(model)
            #if DEBUG
            .task {
                // Paywall tasarımını doğrudan açar: `-onboardingDone YES -LulloPaywallDemo soundPreview`
                guard let context = UserDefaults.standard.string(forKey: "LulloPaywallDemo")
                    .flatMap(PaywallContext.init(rawValue:)) else { return }
                let sound = context == .soundPreview ? model.catalog.sound(id: "train") : nil
                model.showPaywall(context, subject: sound.map(PaywallSubject.sound))
            }
            #endif
            .task {
                // DEBUG: mağaza görüntüleri için hazır durum (bkz. ScreenshotScene)
                guard let scene = ScreenshotScene.current else { return }
                onboardingDone = true
                model.audio.load(ScreenshotScene.demoLayers)
                if scene == .timer { model.timer.start(minutes: 45) }
            }
            .fullScreenCover(item: $model.paywallContext, onDismiss: { model.paywallDismissed() }) {
                PaywallSheet(context: $0).environment(model)
            }
            // Uygulama öne geldiğinde (ör. App Store'da abonelik değişince) premium durumunu tazele.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { model.startWelcomeCountdown() } else { model.stopWelcomeCountdown() }
                if phase == .active {
                    Task { await model.entitlements.refresh() }
                    if onboardingDone { model.requestReviewIfDue() }
                }
            }
        }
        .modelContainer(for: Mix.self)
    }
}
