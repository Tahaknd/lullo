import Foundation

struct SoundCatalog: Sendable {
    let sounds: [Sound]

    /// Test ve yedek (katalog yüklenemezse) için
    init(sounds: [Sound]) { self.sounds = sounds }

    init(data: Data) throws {
        sounds = try JSONDecoder().decode([Sound].self, from: data)
    }

    static func bundled(_ bundle: Bundle = .main) throws -> SoundCatalog {
        guard let url = bundle.url(forResource: "catalog", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try SoundCatalog(data: Data(contentsOf: url))
    }

    func sound(id: String) -> Sound? { sounds.first { $0.id == id } }
    func sounds(in category: SoundCategory) -> [Sound] { sounds.filter { $0.category == category } }
}
