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
                PaywallView(displayCloseButton: false)
                    // iPad'de şablon tüm ekrana yayılıp gerilmesin; telefon genişliğine yakın ortalanmış sütun.
                    .readableWidth(620)
                    .onPurchaseStarted { package in
                        Analytics.track(.purchaseStarted, ["context": context.rawValue,
                                                           "product_id": package.storeProduct.productIdentifier])
                    }
                    .onPurchaseCancelled {
                        Analytics.track(.purchaseCancelled, ["context": context.rawValue])
                    }
                    .onPurchaseFailure { error in
                        Analytics.track(.purchaseFailed, ["context": context.rawValue, "error_code": error.code])
                    }
                    .onPurchaseCompleted { transaction, info in
                        model.paywallConverted = true
                        model.entitlements.apply(info)
                        let premium = info.entitlements[RevenueCatEntitlementService.entitlementId]
                        Analytics.track(.purchaseCompleted, [
                            "context": context.rawValue,
                            "product_id": transaction?.productIdentifier ?? "unknown",
                            "trial": premium?.periodType == .trial,
                        ])
                        if premium?.isActive == true, premium?.periodType == .trial {
                            Task { await TrialReminder.schedule() }
                        }
                        dismiss()
                    }
                    .onRestoreCompleted { info in
                        // Uygulamayı yeniden açmadan premium'un hemen görünmesi için sonucu doğrudan uygula.
                        model.entitlements.apply(info)
                        model.paywallConverted = model.entitlements.isPremium
                        Analytics.track(.restoreCompleted, ["is_premium": model.entitlements.isPremium])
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
        // RevenueCat'in yeni (V2) paywall'ları displayCloseButton'ı yok sayıyor; tam ekranda
        // kullanıcı sıkışmasın diye kapatma düğmesi her zaman uygulamadan gelir.
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.cream.opacity(0.8))
                    .frame(width: 36, height: 36)
                    .background(.white.opacity(0.1), in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(Text("common.close"))
            .padding(.trailing, 12)
            .padding(.top, 4)
        }
        .fontDesign(.rounded)
        .onAppear {
            model.shownPaywall = context
            model.paywallConverted = false
            Analytics.track(.paywallViewed, ["context": context.rawValue])
        }
        // Paywall açıkken eski bir Lifetime satın alımı senkronlanırsa, gereksiz ikinci ödemeyi önlemek için kapat.
        .onChange(of: model.entitlements.isLifetime, initial: true) { _, isLifetime in
            if isLifetime { dismiss() }
        }
    }
}
