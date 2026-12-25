import Foundation
import Observation
import RevenueCat

/// Paywall'daki tek bir satın alma seçeneği. Fiyatlar her zaman App Store'dan, kullanıcının para biriminde gelir.
struct PaywallPlan: Identifiable {
    enum Kind: String { case yearly, weekly, lifetime }
    let kind: Kind
    let price: String
    /// Yıllık planın aylık karşılığı (ör. "$2.50")
    var monthlyPrice: String?
    /// Yalnızca bu Apple Hesabı denemeye uygunsa dolu
    var trialDays: Int?
    var package: Package?
    var id: String { kind.rawValue }
}

@MainActor @Observable
final class PaywallStore {
    enum State { case loading, ready([PaywallPlan]), failed }
    private(set) var state: State = .loading

    func load() async {
        state = .loading
        #if DEBUG
        // Simülatörde App Store ürünleri yok; tasarımı görmek için `-LulloPaywallDemo <context>` (bkz. LulloApp)
        if UserDefaults.standard.string(forKey: "LulloPaywallDemo") != nil { state = .ready(Self.demoPlans); return }
        #endif
        guard Purchases.isConfigured, let offering = try? await Purchases.shared.offerings().current else {
            state = .failed; return
        }
        var plans: [PaywallPlan] = []
        if let yearly = offering.annual {
            let product = yearly.storeProduct
            plans.append(PaywallPlan(kind: .yearly, price: product.localizedPriceString,
                                     monthlyPrice: product.localizedPricePerMonth,
                                     trialDays: await Self.trialDays(for: product), package: yearly))
        }
        if let weekly = offering.weekly {
            plans.append(PaywallPlan(kind: .weekly, price: weekly.storeProduct.localizedPriceString, package: weekly))
        }
        if let lifetime = offering.lifetime {
            plans.append(PaywallPlan(kind: .lifetime, price: lifetime.storeProduct.localizedPriceString, package: lifetime))
        }
        state = plans.isEmpty ? .failed : .ready(plans)
    }

    /// Uygunluk kesin değilse nil: denemesi olmayan birine "ücretsiz" sözü verilmez.
    private static func trialDays(for product: StoreProduct) async -> Int? {
        guard let intro = product.introductoryDiscount, intro.paymentMode == .freeTrial else { return nil }
        let id = product.productIdentifier
        let eligibility = await Purchases.shared.checkTrialOrIntroDiscountEligibility(productIdentifiers: [id])
        guard eligibility[id]?.status == .eligible else { return nil }
        return days(value: intro.subscriptionPeriod.value, unit: intro.subscriptionPeriod.unit)
    }

    static func days(value: Int, unit: SubscriptionPeriod.Unit) -> Int {
        switch unit {
        case .day: value
        case .week: value * 7
        case .month: value * 30
        case .year: value * 365
        @unknown default: value
        }
    }

    #if DEBUG
    static let demoPlans = [
        PaywallPlan(kind: .yearly, price: "$29.99", monthlyPrice: "$2.49", trialDays: 3),
        PaywallPlan(kind: .weekly, price: "$4.99"),
        PaywallPlan(kind: .lifetime, price: "$59.99"),
    ]
    #endif
}
