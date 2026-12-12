import Testing
@testable import SleepMixer

@Suite struct FeatureGateTests {
    let free = FeatureGate(isPremium: false)
    let premium = FeatureGate(isPremium: true)

    @Test func freeUserCannotPlayPremiumSound() {
        #expect(free.checkPlay(isPremiumSound: true, activeLayerCount: 0) == .lockedSound)
        #expect(free.checkPlay(isPremiumSound: false, activeLayerCount: 0) == nil)
    }

    @Test func freeUserLimitedToTwoLayers() {
        #expect(free.checkPlay(isPremiumSound: false, activeLayerCount: 1) == nil)
        #expect(free.checkPlay(isPremiumSound: false, activeLayerCount: 2) == .layerLimit)
    }

    @Test func freeUserTimerUpTo30Minutes() {
        #expect(free.checkTimer(minutes: 30) == nil)
        #expect(free.checkTimer(minutes: 60) == .timerLimit)
        #expect(free.checkTimer(minutes: nil) == .timerLimit) // sonsuz
    }

    @Test func freeUserCanSaveOneMix() {
        #expect(free.checkSaveMix(existingCount: 0) == nil)
        #expect(free.checkSaveMix(existingCount: 1) == .mixLimit)
    }

    @Test func freeUserCannotOpenPremiumPreset() {
        #expect(free.checkPreset(isPremiumPreset: true) == .lockedPreset)
    }

    @Test func premiumHasNoLimits() {
        #expect(premium.checkPlay(isPremiumSound: true, activeLayerCount: 20) == nil)
        #expect(premium.checkTimer(minutes: nil) == nil)
        #expect(premium.checkSaveMix(existingCount: 100) == nil)
        #expect(premium.checkPreset(isPremiumPreset: true) == nil)
    }
}
