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
            .fullScreenCover(item: $model.paywallContext, onDismiss: { model.paywallDismissed() }) {
                PaywallSheet(context: $0).environment(model)
            }
            // Uygulama öne geldiğinde (ör. App Store'da abonelik değişince) premium durumunu tazele.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await model.entitlements.refresh() } }
            }
        }
        .modelContainer(for: Mix.self)
    }
}
