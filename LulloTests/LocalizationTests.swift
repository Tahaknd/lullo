import Testing
import Foundation
@testable import Lullo

@Suite struct LocalizationTests {
    @Test func everySoundAndPresetHasEnglishName() throws {
        let catalog = try SoundCatalog.bundled()
        let keys = catalog.sounds.map { "sound.\($0.id)" } + PresetMix.all.map { "preset.\($0.id)" }
        for key in keys {
            let value = Bundle.main.localizedString(forKey: key, value: "__missing__", table: nil)
            #expect(value != "__missing__" && value != key, "çeviri yok: \(key)")
        }
    }

    @Test func everyGoalHasAPaywallHeadline() {
        for goal in Goal.allCases {
            let key = "paywall.headline.goal.\(goal.rawValue)"
            #expect(Bundle.main.localizedString(forKey: key, value: "__missing__", table: nil) != "__missing__")
        }
    }
}
