import SwiftUI
import StoreKit

struct RootView: View {
    init() {
        let appearance = UITabBarAppearance()
        appearance.configureWithTransparentBackground()
        appearance.backgroundColor = UIColor(Theme.skyBottom).withAlphaComponent(0.92)
        let item = appearance.stackedLayoutAppearance
        item.normal.iconColor = UIColor(Theme.lavender).withAlphaComponent(0.55)
        item.normal.titleTextAttributes = [.foregroundColor: UIColor(Theme.lavender).withAlphaComponent(0.55)]
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    @Environment(AppModel.self) private var model
    @Environment(\.requestReview) private var requestReview
    @State private var tab = ScreenshotScene.current == .mixes ? "mixes" : "mixer"

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { MixerView() }
                .tabItem { Label { Text("tab.mixer") } icon: { Image(systemName: "sparkles") } }
                .tag("mixer")
            NavigationStack { MixesView() }
                .tabItem { Label { Text("tab.mixes") } icon: { Image(systemName: "square.stack.fill") } }
                .tag("mixes")
            NavigationStack { SettingsView() }
                .tabItem { Label { Text("tab.settings") } icon: { Image(systemName: "gearshape.fill") } }
                .tag("settings")
        }
        .onChange(of: tab, initial: true) { _, tab in Analytics.track(.tabViewed, ["tab": tab]) }
        .onChange(of: model.reviewRequested, initial: true) { _, requested in
            guard requested else { return }
            Task {
                try? await Task.sleep(for: .seconds(1.5))   // kaydetme uyarısı / açılış animasyonu bitsin
                requestReview()
                model.reviewRequested = false
            }
        }
        .tint(Theme.cream)
        .fontDesign(.rounded)
        .preferredColorScheme(.dark)
    }
}
