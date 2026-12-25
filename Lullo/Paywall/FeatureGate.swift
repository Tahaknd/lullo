import Foundation

/// Bir kural aşıldığında hangi bağlamda paywall gösterileceği
enum PaywallContext: String, Identifiable, Equatable, Sendable {
    case onboarding, lockedSound, layerLimit, timerLimit, mixLimit, lockedPreset, presetPreview, soundPreview, settings
    var id: String { rawValue }
}

/// Paywall'ı açtıran ya da ön dinlenen içerik
enum PaywallSubject: Equatable, Sendable {
    case sound(Sound)
    case preset(PresetMix)

    var id: String {
        switch self {
        case .sound(let sound): "sound.\(sound.id)"
        case .preset(let preset): "preset.\(preset.id)"
        }
    }
    var name: String {
        switch self {
        case .sound(let sound): String(localized: sound.nameKey)
        case .preset(let preset): String(localized: preset.nameKey)
        }
    }
    var previewContext: PaywallContext {
        switch self { case .sound: .soundPreview; case .preset: .presetPreview }
    }
    var analytics: [String: Any] {
        switch self {
        case .sound(let sound): ["sound_id": sound.id, "kind": "sound"]
        case .preset(let preset): ["preset_id": preset.id, "kind": "preset"]
        }
    }
}

struct FeatureGate: Sendable {
    static let freeMaxLayers = 2
    static let freeMaxTimerMinutes = 30
    static let freeMaxMixes = 1

    let isPremium: Bool

    func checkPlay(isPremiumSound: Bool, activeLayerCount: Int) -> PaywallContext? {
        guard !isPremium else { return nil }
        if isPremiumSound { return .lockedSound }
        if activeLayerCount >= Self.freeMaxLayers { return .layerLimit }
        return nil
    }

    /// `minutes == nil` sonsuz demektir
    func checkTimer(minutes: Int?) -> PaywallContext? {
        guard !isPremium else { return nil }
        guard let minutes, minutes <= Self.freeMaxTimerMinutes else { return .timerLimit }
        return nil
    }

    func checkSaveMix(existingCount: Int) -> PaywallContext? {
        guard !isPremium else { return nil }
        return existingCount >= Self.freeMaxMixes ? .mixLimit : nil
    }

    func checkPreset(isPremiumPreset: Bool) -> PaywallContext? {
        guard !isPremium else { return nil }
        return isPremiumPreset ? .lockedPreset : nil
    }
}
