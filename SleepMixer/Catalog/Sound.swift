import Foundation

enum SoundCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case noise, water, nature, place, melodic
    var id: String { rawValue }
    var titleKey: LocalizedStringResource {
        switch self {
        case .noise: "category.noise"
        case .water: "category.water"
        case .nature: "category.nature"
        case .place: "category.place"
        case .melodic: "category.melodic"
        }
    }
}

enum GeneratorType: String, Codable, Sendable {
    case white, pink, brown, binauralAlpha, binauralTheta, ambientPad
}

enum SoundSource: Equatable, Sendable {
    case generated(GeneratorType)
    case file(String)
}

struct Sound: Identifiable, Equatable, Decodable, Sendable {
    let id: String
    let category: SoundCategory
    let source: SoundSource
    let isPremium: Bool
    let icon: String

    var nameKey: LocalizedStringResource { LocalizedStringResource(stringLiteral: "sound.\(id)") }

    private enum CodingKeys: String, CodingKey { case id, category, kind, generator, fileName, isPremium, icon }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        category = try c.decode(SoundCategory.self, forKey: .category)
        isPremium = try c.decode(Bool.self, forKey: .isPremium)
        icon = try c.decode(String.self, forKey: .icon)
        switch try c.decode(String.self, forKey: .kind) {
        case "generated": source = .generated(try c.decode(GeneratorType.self, forKey: .generator))
        case "file": source = .file(try c.decode(String.self, forKey: .fileName))
        case let other:
            throw DecodingError.dataCorruptedError(forKey: .kind, in: c, debugDescription: "Unknown kind \(other)")
        }
    }
}
