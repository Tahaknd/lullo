import SwiftUI
import SwiftData

@main
struct SleepMixerApp: App {
    @State private var model = AppModel(entitlements: RevenueCatEntitlementService())
    @AppStorage("onboardingDone") private var onboardingDone = false

    var body: some Scene {
        WindowGroup {
            Group {
                if onboardingDone { RootView() } else { OnboardingFlow() }
            }
            .environment(model)
            .sheet(item: $model.paywallContext) { PaywallSheet(context: $0) }
        }
        .modelContainer(for: Mix.self)
    }
}
