import Foundation

/// Mağaza ekran görüntülerini otomatik çekmek için (yalnızca DEBUG).
/// Örnek: `xcrun simctl launch <cihaz> com.tahaknd.lullo -LulloScreenshots YES -LulloScene timer -AppleLanguages "(de)"`
/// Uygulama onboarding'i atlar, örnek bir miks çalar ve istenen ekranı açar.
enum ScreenshotScene: String {
    case mixer, timer, mixes, sounds

    static var current: ScreenshotScene? {
        #if DEBUG
        guard UserDefaults.standard.bool(forKey: "LulloScreenshots") else { return nil }
        return UserDefaults.standard.string(forKey: "LulloScene").flatMap(ScreenshotScene.init(rawValue:))
        #else
        return nil
        #endif
    }

    /// Ekran görüntülerinde çalan örnek miks.
    static let demoLayers = [
        MixLayer(soundId: "rain_light", volume: 0.6),
        MixLayer(soundId: "brown", volume: 0.55),
        MixLayer(soundId: "waves", volume: 0.6),
    ]
}
