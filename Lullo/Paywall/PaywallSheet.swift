import SwiftUI
import RevenueCat
import RevenueCatUI

struct PaywallSheet: View {
    let context: PaywallContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppModel.self) private var model

    var body: some View {
        // Tam ekran: başlık, görsel ve paketler RevenueCat şablonundan gelir. Üstüne ek başlık
        // koymak küçük ekranlarda (iPhone 11, SE) şablonu sıkıştırıyordu.
        VStack(spacing: 0) {
            if RevenueCatEntitlementService.isConfigured {
                // Tasarım, fiyat vurgusu, deneme zaman çizelgesi ve geri yükle/koşullar düğmeleri
                // RevenueCat panelindeki paywall şablonundan gelir; uygulama güncellenmeden değiştirilebilir.
                PaywallView(displayCloseButton: true)
                    .onPurchaseCompleted { info in
                        model.entitlements.apply(info)
                        let premium = info.entitlements[RevenueCatEntitlementService.entitlementId]
                        if premium?.isActive == true, premium?.periodType == .trial {
                            Task { await TrialReminder.schedule() }
                        }
                        dismiss()
                    }
                    .onRestoreCompleted { info in
                        // Uygulamayı yeniden açmadan premium'un hemen görünmesi için sonucu doğrudan uygula.
                        model.entitlements.apply(info)
                        dismiss()
                    }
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
        .background(NightBackground().ignoresSafeArea())
        .fontDesign(.rounded)
    }
}
