import Foundation
import PostHog
import RevenueCat

/// Ürün analitiği (PostHog, EU sunucusu). Kimlik yok: kullanıcı anonim bir cihaz kimliğiyle sayılır,
/// IP'ler projede anonimleştirilir, oturum kaydı ve otomatik dokunma takibi kapalıdır.
/// Anahtar girilmemişse (Secrets.xcconfig → POSTHOG_API_KEY) hiçbir şey gönderilmez.
@MainActor
enum Analytics {
    static let host = "https://eu.i.posthog.com"

    static var apiKey: String? {
        let key = Bundle.main.object(forInfoDictionaryKey: "PostHogAPIKey") as? String ?? ""
        return key.hasPrefix("phc_") ? key : nil
    }

    private static var isEnabled = false

    /// Debug build'ler (simülatör, ekran görüntüsü çekimi) ve testler canlı veriyi kirletmesin.
    /// Debug'da analitiği denemek için: `-LulloAnalytics YES` başlatma argümanı.
    static var isAllowedInThisBuild: Bool {
        let env = ProcessInfo.processInfo.environment
        if env["XCTestConfigurationFilePath"] != nil || env["XCTestBundlePath"] != nil { return false }
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "LulloAnalytics")
        #else
        return true
        #endif
    }

    static func configure() {
        guard isAllowedInThisBuild, let key = apiKey, !isEnabled else { return }
        let config = PostHogConfig(apiKey: key, host: host)
        config.captureApplicationLifecycleEvents = true   // Application Installed / Opened / Backgrounded
        config.captureScreenViews = false                 // SwiftUI'da güvenilmez; sekmeleri kendimiz yolluyoruz
        config.sessionReplay = false
        config.personProfiles = .identifiedOnly           // anonim olaylar; kişi profili oluşturulmaz
        PostHogSDK.shared.setup(config)
        isEnabled = true

        #if DEBUG
        PostHogSDK.shared.register(["build": "debug"])
        #else
        PostHogSDK.shared.register(["build": "release"])
        #endif

        // RevenueCat → PostHog entegrasyonu deneme/yenileme/iptal olaylarını aynı kişiye yazabilsin.
        if Purchases.isConfigured {
            Purchases.shared.attribution.setAttributes(["$posthogUserId": PostHogSDK.shared.getDistinctId()])
        }
    }

    static func track(_ event: Event, _ properties: [String: Any] = [:]) {
        guard isEnabled else { return }
        PostHogSDK.shared.capture(event.rawValue, properties: properties)
    }

    /// Her olaya eklenen premium durumu (paywall dönüşümünü ayırmak için).
    static func setPremium(_ isPremium: Bool, lifetime: Bool) {
        guard isEnabled else { return }
        PostHogSDK.shared.register(["is_premium": isPremium, "is_lifetime": lifetime])
    }

    enum Event: String {
        case onboardingStepViewed = "onboarding_step_viewed"
        case onboardingCompleted = "onboarding_completed"
        case tabViewed = "tab_viewed"
        case soundToggled = "sound_toggled"
        case presetOpened = "preset_opened"
        case timerStarted = "timer_started"
        case mixSaved = "mix_saved"
        case paywallViewed = "paywall_viewed"
        case paywallClosed = "paywall_closed"
        case purchaseStarted = "purchase_started"
        case purchaseCompleted = "purchase_completed"
        case purchaseCancelled = "purchase_cancelled"
        case purchaseFailed = "purchase_failed"
        case restoreCompleted = "restore_completed"
        case reviewPrompted = "review_prompted"
        case presetPreviewStarted = "preset_preview_started"
        case presetPreviewEnded = "preset_preview_ended"
    }
}
