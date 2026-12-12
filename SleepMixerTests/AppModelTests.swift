import Testing
@testable import SleepMixer

@Suite @MainActor struct AppModelTests {
    @Test func lockedActionsOpenPaywallWithContext() throws {
        let model = AppModel(entitlements: MockEntitlementService(isPremium: false))
        let premiumSound = try #require(model.catalog.sounds.first { $0.isPremium })
        model.tapSound(premiumSound)
        #expect(model.paywallContext == .lockedSound)

        model.startTimer(minutes: 60)
        #expect(model.paywallContext == .timerLimit)

        model.openPreset(try #require(PresetMix.all.first { $0.isPremium }))
        #expect(model.paywallContext == .lockedPreset)
        #expect(model.audio.mix.layers.isEmpty)
    }
}
