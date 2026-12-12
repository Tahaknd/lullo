import SwiftUI
import RevenueCat
import RevenueCatUI

struct PaywallSheet: View {
    let context: PaywallContext
    @Environment(\.dismiss) private var dismiss

    var headline: LocalizedStringResource {
        switch context {
        case .onboarding: "paywall.headline.onboarding"
        case .lockedSound: "paywall.headline.locked_sound"
        case .layerLimit: "paywall.headline.layer_limit"
        case .timerLimit: "paywall.headline.timer_limit"
        case .mixLimit: "paywall.headline.mix_limit"
        case .lockedPreset: "paywall.headline.locked_preset"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(headline)
                .font(.headline)
                .foregroundStyle(Theme.cream)
                .multilineTextAlignment(.center)
                .padding()
            if RevenueCatEntitlementService.isConfigured {
                // Tasarım, fiyat vurgusu, deneme zaman çizelgesi ve geri yükle/koşullar düğmeleri
                // RevenueCat panelindeki paywall şablonundan gelir; uygulama güncellenmeden değiştirilebilir.
                PaywallView(displayCloseButton: true)
                    .onPurchaseCompleted { info in
                        let premium = info.entitlements[RevenueCatEntitlementService.entitlementId]
                        if premium?.isActive == true, premium?.periodType == .trial {
                            Task { await TrialReminder.schedule() }
                        }
                        dismiss()
                    }
                    .onRestoreCompleted { _ in dismiss() }
            } else {
                // RevenueCat API anahtarı henüz girilmedi (Task 17)
                Spacer()
                Text("paywall.unavailable").foregroundStyle(Theme.mist).padding()
                Button { dismiss() } label: { Text("common.close") }
                    .buttonStyle(CreamButtonStyle())
                    .padding(.horizontal, 40)
                Spacer()
            }
        }
        .background(NightBackground())
        .fontDesign(.rounded)
    }
}
