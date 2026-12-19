import Testing
@testable import Lullo

@Suite @MainActor struct AppModelTests {
    @Test func lockedActionsOpenPaywallWithContext() throws {
        let model = AppModel(entitlements: MockEntitlementService(isPremium: false))
        let premiumSound = try #require(model.catalog.sounds.first { $0.isPremium })
        model.tapSound(premiumSound)
        #expect(model.paywallContext == .lockedSound)

        model.startTimer(minutes: 60)
        #expect(model.paywallContext == .timerLimit)

        // Kilitli hazır karışım önce ön dinleme başlatır (PresetPreviewTests).
        model.paywallContext = nil
        model.openPreset(try #require(PresetMix.all.first { $0.isPremium }))
        #expect(model.paywallContext == nil)
        #expect(model.preview != nil)
    }
}

@Suite @MainActor struct PresetPreviewTests {
    private func lockedPreset() throws -> PresetMix { try #require(PresetMix.all.first { $0.isPremium }) }

    @Test func lockedPresetPlaysPreviewFirstThenOpensPaywall() async throws {
        let model = AppModel(entitlements: MockEntitlementService(isPremium: false))
        model.previewDuration = .milliseconds(50)
        let preset = try lockedPreset()
        model.openPreset(preset)
        #expect(model.paywallContext == nil)
        #expect(model.preview?.presetId == preset.id)
        #expect(!model.audio.mix.layers.isEmpty)

        try await Task.sleep(for: .milliseconds(300))
        #expect(model.preview == nil)
        #expect(model.audio.mix.layers.isEmpty)
        #expect(model.paywallContext == .presetPreview)
    }

    @Test func secondTapOnSamePresetGoesStraightToPaywall() throws {
        let model = AppModel(entitlements: MockEntitlementService(isPremium: false))
        let preset = try lockedPreset()
        model.openPreset(preset)
        model.finishPreview()
        model.paywallContext = nil
        model.openPreset(preset)
        #expect(model.preview == nil)
        #expect(model.paywallContext == .lockedPreset)
    }

    @Test func openingAnotherMixCancelsPreviewWithoutPaywall() async throws {
        let model = AppModel(entitlements: MockEntitlementService(isPremium: false))
        model.previewDuration = .milliseconds(50)
        model.openPreset(try lockedPreset())
        model.loadSavedMix([MixLayer(soundId: "rain_light", volume: 0.5)])
        try await Task.sleep(for: .milliseconds(300))
        #expect(model.preview == nil)
        #expect(model.paywallContext == nil)
        #expect(model.audio.mix.layers.count == 1)
    }

    @Test func premiumUsersNeverSeeAPreview() throws {
        let model = AppModel(entitlements: MockEntitlementService(isPremium: true))
        model.openPreset(try lockedPreset())
        #expect(model.preview == nil)
        #expect(model.paywallContext == nil)
        #expect(!model.audio.mix.layers.isEmpty)
    }
}
