import Foundation
import Observation
import RevenueCat
import StoreKit

@MainActor
protocol EntitlementService: AnyObject, Observable {
    var isPremium: Bool { get }
    /// Premium tek seferlik Lifetime satın alımından geliyor; yönetilecek abonelik yok.
    var isLifetime: Bool { get }
    func refresh() async
    func restore() async throws
    /// Paywall'dan dönen satın alma / geri yükleme sonucunu hemen uygular.
    func apply(_ info: CustomerInfo)
}

extension EntitlementService {
    var gate: FeatureGate { FeatureGate(isPremium: isPremium) }
}

@MainActor @Observable
final class RevenueCatEntitlementService: EntitlementService {
    static let entitlementId = "premium"
    /// App Store Connect'teki "Lullo Premium" abonelik grubu; yönetim ekranı yalnızca bunu gösterir.
    static let subscriptionGroupID = "22694728"
    static let lifetimeProductId = "lullo.lifetime"
    private(set) var isPremium = false
    private(set) var isLifetime = false

    /// Gerçek bir API anahtarı girilmeden (Task 17) RevenueCat yapılandırılmaz;
    /// uygulama ücretsiz katmanda çalışır, paywall yer tutucu gösterir.
    static var apiKey: String? {
        let key = Bundle.main.object(forInfoDictionaryKey: "RevenueCatAPIKey") as? String ?? ""
        return key.isEmpty || key.contains("REPLACE_ME") ? nil : key
    }
    static var isConfigured: Bool { Purchases.isConfigured }

    init() {
        guard let key = Self.apiKey else { return }
        if !Purchases.isConfigured {
            Purchases.logLevel = .warn
            Purchases.configure(withAPIKey: key)
            // Apple Ads: hangi reklam/anahtar kelimeden geldiğini RevenueCat'e bildirir (ATT gerekmez).
            Purchases.shared.attribution.enableAdServicesAttributionTokenCollection()
        }
        Task { await listen() }
        // Açılışta önbelleği beklemeden sunucudaki güncel durumu da çek.
        Task { await refresh() }
    }

    func refresh() async {
        guard Self.isConfigured else { return }
        if let info = try? await Purchases.shared.customerInfo() { apply(info) }
        // Yeniden yükleme sonrası RevenueCat yeni anonim kullanıcıyı eski satın alımlarla eşleştirmez.
        // Cihazdaki Apple hesabında Lullo satın alımı varsa (ör. Lifetime) sessizce senkronla; yoksa
        // kullanıcı onboarding paywall'ında zaten sahip olduğu premium'u tekrar satın alabiliyordu.
        if !isPremium, await Self.hasStoreKitEntitlement(),
           let info = try? await Purchases.shared.syncPurchases() {
            apply(info)
        }
    }

    static let productIds: Set<String> = ["lullo.weekly", "lullo.yearly", lifetimeProductId]

    /// StoreKit 2 ile cihazdaki aktif Lullo satın alımlarına bakar; parola sormaz.
    private static func hasStoreKitEntitlement() async -> Bool {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, productIds.contains(transaction.productID) {
                return true
            }
        }
        return false
    }

    func restore() async throws {
        guard Self.isConfigured else { throw CocoaError(.featureUnsupported) }
        apply(try await Purchases.shared.restorePurchases())
    }

    /// Satın alma, yenileme ve iptal değişikliklerini dinler. Çevrimdışıyken RevenueCat önbelleği kullanılır.
    private func listen() async {
        for await info in Purchases.shared.customerInfoStream { apply(info) }
    }

    func apply(_ info: CustomerInfo) {
        isPremium = info.entitlements[Self.entitlementId]?.isActive == true
        isLifetime = isPremium && info.nonSubscriptions.contains { $0.productIdentifier == Self.lifetimeProductId }
        Analytics.setPremium(isPremium, lifetime: isLifetime)
    }
}

@MainActor @Observable
final class MockEntitlementService: EntitlementService {
    var isPremium: Bool
    var isLifetime = false
    init(isPremium: Bool) { self.isPremium = isPremium }
    func refresh() async {}
    func restore() async throws { isPremium = true }
    func apply(_ info: CustomerInfo) {}
}
