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
        return RevenueCatEntitlementService()
    }
    @AppStorage("onboardingDone") private var onboardingDone = false

    var body: some Scene {
        WindowGroup {
            Group {
                if onboardingDone { RootView() } else { OnboardingFlow() }
            }
            .environment(model)
            .fullScreenCover(item: $model.paywallContext) { PaywallSheet(context: $0) }
        }
        .modelContainer(for: Mix.self)
    }
}
