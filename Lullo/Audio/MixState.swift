struct MixState: Equatable, Sendable {
    static let defaultVolume: Float = 0.6
    private(set) var layers: [MixLayer] = []

    func contains(_ id: String) -> Bool { layers.contains { $0.soundId == id } }
    func volume(for id: String) -> Float? { layers.first { $0.soundId == id }?.volume }

    mutating func toggle(_ id: String) {
        if contains(id) { layers.removeAll { $0.soundId == id } }
        else { layers.append(MixLayer(soundId: id, volume: Self.defaultVolume)) }
    }

    mutating func setVolume(_ v: Float, for id: String) {
        guard let i = layers.firstIndex(where: { $0.soundId == id }) else { return }
        layers[i].volume = min(max(v, 0), 1)
    }

    mutating func load(_ newLayers: [MixLayer]) { layers = newLayers }
    mutating func clear() { layers = [] }
}
