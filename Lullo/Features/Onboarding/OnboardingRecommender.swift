enum Goal: String, CaseIterable, Identifiable, Sendable {
    case sleep, focus, relax, baby
    var id: String { rawValue }
    var icon: String {
        switch self { case .sleep: "moon.zzz"; case .focus: "scope"; case .relax: "leaf"; case .baby: "figure.and.child.holdinghands" }
    }
}

enum OnboardingRecommender {
    /// Paywall başlığında kullanılacak tek hedef; önceliği hazır karışım seçimiyle aynı.
    static func primaryGoal(for goals: Set<Goal>) -> Goal {
        [.sleep, .focus, .baby, .relax].first(where: goals.contains) ?? .sleep
    }

    static func preset(for goals: Set<Goal>) -> PresetMix {
        let id: String
        if goals.contains(.sleep) { id = "rainy_cabin" }
        else if goals.contains(.focus) { id = "deep_focus" }
        else { id = "ocean_night" }
        return PresetMix.all.first { $0.id == id }!
    }
}
