import SwiftUI
import StoreKit

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var showManage = false
    @State private var restoreMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ScreenHeader(eyebrow: nil, title: Text("tab.settings"))

                if model.entitlements.isPremium {
                    HStack(spacing: 14) {
                        Image(systemName: "moon.stars.fill").font(.title2).foregroundStyle(Theme.ink)
                        Text(model.entitlements.isLifetime ? "settings.premium_lifetime" : "settings.premium_active")
                            .font(.headline).foregroundStyle(Theme.ink)
                        Spacer()
                    }
                    .padding(20)
                    .background(LinearGradient(colors: [Theme.cream, Theme.lavender], startPoint: .topLeading,
                                               endPoint: .bottomTrailing),
                                in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .padding(.horizontal, 20)
                } else {
                    Button { model.paywallContext = .onboarding } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            Image(systemName: "moon.stars.fill").font(.title)
                            Text("settings.go_premium").font(.title3.weight(.semibold))
                        }
                        .foregroundStyle(Theme.cream)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(22)
                        .background(Theme.gradient(for: "premium"),
                                    in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                    }
                    .buttonStyle(SoftPressStyle())
                    .padding(.horizontal, 20)
                }

                // Lifetime sahibinin yönetecek aboneliği yok; bu kart hiç gösterilmez.
                if !model.entitlements.isLifetime {
                VStack(spacing: 0) {
                    // Premium kullanıcının geri yüklemeye ihtiyacı yok; yalnızca aboneliğini yönetir.
                    if model.entitlements.isPremium {
                        row(icon: "creditcard", title: "settings.manage_subscription") { showManage = true }
                    } else {
                        row(icon: "arrow.clockwise", title: "settings.restore") {
                            Task {
                                do {
                                    try await model.entitlements.restore()
                                    // Geri yükleme hata vermese de bu Apple Hesabında satın alım olmayabilir.
                                    restoreMessage = String(localized: model.entitlements.isPremium
                                                            ? "settings.restore_ok" : "settings.restore_none")
                                } catch { restoreMessage = String(localized: "settings.restore_failed") }
                            }
                        }
                    }
                }
                .glassCard()
                .padding(.horizontal, 20)
                }

                VStack(spacing: 0) {
                    link(icon: "hand.raised", title: "settings.privacy", url: "https://tahaknd.github.io/lullo/privacy/")
                    divider
                    link(icon: "doc.text", title: "settings.terms",
                         url: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")
                }
                .glassCard()
                .padding(.horizontal, 20)
            }
            .padding(.bottom, 24)
            .readableWidth()
        }
        .scrollIndicators(.hidden)
        .background(NightBackground())
        .toolbar(.hidden, for: .navigationBar)
        .manageSubscriptionsSheet(isPresented: $showManage,
                                   subscriptionGroupID: RevenueCatEntitlementService.subscriptionGroupID)
        .alert(restoreMessage ?? "", isPresented: Binding(get: { restoreMessage != nil }, set: { if !$0 { restoreMessage = nil } })) {}
    }

    private var divider: some View {
        Rectangle().fill(.white.opacity(0.06)).frame(height: 1).padding(.leading, 58)
    }

    private func rowLabel(icon: String, title: LocalizedStringKey) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.body.weight(.medium))
                .foregroundStyle(Theme.lavender)
                .frame(width: 26)
            Text(title).foregroundStyle(Theme.cream)
            Spacer()
            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.mist.opacity(0.4))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .contentShape(Rectangle())
    }

    private func row(icon: String, title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) { rowLabel(icon: icon, title: title) }.buttonStyle(.plain)
    }

    private func link(icon: String, title: LocalizedStringKey, url: String) -> some View {
        Link(destination: URL(string: url)!) { rowLabel(icon: icon, title: title) }
    }
}
