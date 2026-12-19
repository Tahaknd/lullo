import Foundation

/// Bir kural aşıldığında hangi bağlamda paywall gösterileceği
enum PaywallContext: String, Identifiable, Equatable, Sendable {
    case onboarding, lockedSound, layerLimit, timerLimit, mixLimit, lockedPreset, presetPreview
    var id: String { rawValue }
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
