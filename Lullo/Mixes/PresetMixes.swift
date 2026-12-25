import Foundation

struct PresetMix: Identifiable, Equatable, Sendable {
    let id: String
    let isPremium: Bool
    let layers: [MixLayer]
    var nameKey: LocalizedStringResource { LocalizedStringResource(stringLiteral: "preset.\(id)") }

    static let all: [PresetMix] = [
        .init(id: "rainy_cabin", isPremium: false, layers: [.init(soundId: "rain_light", volume: 0.8), .init(soundId: "fireplace", volume: 0.5)]),
        .init(id: "deep_focus", isPremium: false, layers: [.init(soundId: "brown", volume: 0.6), .init(soundId: "rain_light", volume: 0.4)]),
        .init(id: "ocean_night", isPremium: false, layers: [.init(soundId: "waves", volume: 0.8), .init(soundId: "pink", volume: 0.2)]),
        .init(id: "night_train", isPremium: true, layers: [.init(soundId: "train", volume: 0.7), .init(soundId: "rain_heavy", volume: 0.3), .init(soundId: "brown", volume: 0.2)]),
        .init(id: "summer_night", isPremium: true, layers: [.init(soundId: "crickets", volume: 0.6), .init(soundId: "wind", volume: 0.3), .init(soundId: "forest", volume: 0.4)]),
        .init(id: "storm", isPremium: true, layers: [.init(soundId: "rain_heavy", volume: 0.8), .init(soundId: "thunder", volume: 0.5), .init(soundId: "wind", volume: 0.4)]),
        .init(id: "coffee_shop", isPremium: true, layers: [.init(soundId: "cafe", volume: 0.7), .init(soundId: "rain_roof", volume: 0.3)]),
        .init(id: "study_hall", isPremium: true, layers: [.init(soundId: "library", volume: 0.6), .init(soundId: "keyboard", volume: 0.3), .init(soundId: "binaural_alpha", volume: 0.2)]),
        .init(id: "meditation", isPremium: true, layers: [.init(soundId: "singing_bowl", volume: 0.5), .init(soundId: "ambient_pad", volume: 0.5), .init(soundId: "stream", volume: 0.3)]),
        .init(id: "red_eye", isPremium: true, layers: [.init(soundId: "airplane", volume: 0.8), .init(soundId: "brown", volume: 0.3)]),
        .init(id: "city_rain", isPremium: true, layers: [.init(soundId: "night_city", volume: 0.5), .init(soundId: "rain_roof", volume: 0.6)]),
        .init(id: "dream", isPremium: true, layers: [.init(soundId: "binaural_theta", volume: 0.3), .init(soundId: "ambient_pad", volume: 0.5), .init(soundId: "wind_chimes", volume: 0.2)]),
    ]
}
