import Testing
@testable import SleepMixer

@Suite struct OnboardingRecommenderTests {
    @Test func sleepGoalRecommendsRainyCabin() {
        #expect(OnboardingRecommender.preset(for: [.sleep]).id == "rainy_cabin")
    }
    @Test func focusGoalRecommendsDeepFocus() {
        #expect(OnboardingRecommender.preset(for: [.focus]).id == "deep_focus")
    }
    @Test func relaxOrBabyRecommendsOceanNight() {
        #expect(OnboardingRecommender.preset(for: [.relax]).id == "ocean_night")
        #expect(OnboardingRecommender.preset(for: [.baby]).id == "ocean_night")
    }
    @Test func recommendationIsAlwaysFree() {
        for goals in [[Goal.sleep], [.focus], [.relax], [.baby], [.sleep, .focus], []] {
            #expect(!OnboardingRecommender.preset(for: Set(goals)).isPremium)
        }
    }
}
