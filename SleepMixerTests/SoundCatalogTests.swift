import Testing
import Foundation
@testable import SleepMixer

@Suite struct SoundCatalogTests {
    let json = """
    [
      {"id":"white","category":"noise","kind":"generated","generator":"white","isPremium":false,"icon":"waveform"},
      {"id":"rain_light","category":"water","kind":"file","fileName":"rain_light.m4a","isPremium":true,"icon":"cloud.rain"}
    ]
    """.data(using: .utf8)!

    @Test func decodesSounds() throws {
        let catalog = try SoundCatalog(data: json)
        #expect(catalog.sounds.count == 2)
        #expect(catalog.sound(id: "white")?.source == .generated(.white))
        #expect(catalog.sound(id: "rain_light")?.source == .file("rain_light.m4a"))
        #expect(catalog.sounds(in: .water).map(\.id) == ["rain_light"])
    }

    @Test func bundledCatalogHasEightFreeSounds() throws {
        let catalog = try SoundCatalog.bundled()
        #expect(catalog.sounds.filter { !$0.isPremium }.count == 8)
        #expect(catalog.sounds.count >= 25)
    }

    /// Task 8: ses dosyaları eklenene kadar FAIL eder (beklenen). Eksik dosyaları listeler.
    @Test func everyFileSoundIsBundled() throws {
        let catalog = try SoundCatalog.bundled()
        for sound in catalog.sounds {
            if case .file(let name) = sound.source {
                let base = (name as NSString).deletingPathExtension
                #expect(Bundle.main.url(forResource: base, withExtension: "m4a") != nil, "eksik: \(name)")
            }
        }
    }
}
