import Foundation
import SwiftData

struct MixLayer: Codable, Hashable, Sendable {
    var soundId: String
    var volume: Float
}

@Model
final class Mix {
    var name: String
    var layers: [MixLayer]
    var createdAt: Date

    init(name: String, layers: [MixLayer], createdAt: Date = .now) {
        self.name = name
        self.layers = layers
        self.createdAt = createdAt
    }
}
