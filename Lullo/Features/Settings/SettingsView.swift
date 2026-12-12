import SwiftUI
import StoreKit

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var showManage = false
    @State private var restoreMessage: String?

    var body: some View {
        List {
            Section {
                if model.entitlements.isPremium {
                    Label { Text("settings.premium_active") } icon: { Image(systemName: "checkmark.seal.fill") }
                    Button { showManage = true } label: { Text("settings.manage_subscription") }
                } else {
                    Button { model.paywallContext = .onboarding } label: { Text("settings.go_premium") }
                }
                Button {
                    Task {
                        do { try await model.entitlements.restore(); restoreMessage = String(localized: "settings.restore_ok") }
                        catch { restoreMessage = String(localized: "settings.restore_failed") }
                    }
                } label: { Text("settings.restore") }
            }
            Section {
                // TODO(yayın öncesi): gerçek gizlilik politikası sayfası (App Store için zorunlu)
                Link(destination: URL(string: "https://tahaknd.github.io/lullo/privacy/")!) { Text("settings.privacy") }
                Link(destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!) { Text("settings.terms") }
            }
        }
        .navigationTitle(Text("tab.settings"))
        .manageSubscriptionsSheet(isPresented: $showManage)
        .alert(restoreMessage ?? "", isPresented: Binding(get: { restoreMessage != nil }, set: { if !$0 { restoreMessage = nil } })) {}
    }
}
