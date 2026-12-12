import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack { MixerView() }
                .tabItem { Label { Text("tab.mixer") } icon: { Image(systemName: "slider.vertical.3") } }
            NavigationStack { MixesView() }
                .tabItem { Label { Text("tab.mixes") } icon: { Image(systemName: "square.stack") } }
            NavigationStack { SettingsView() }
                .tabItem { Label { Text("tab.settings") } icon: { Image(systemName: "gearshape") } }
        }
        .preferredColorScheme(.dark)
    }
}
