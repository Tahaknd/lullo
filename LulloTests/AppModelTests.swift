import Testing
import Foundation
@testable import Lullo

/// Testler uygulamanın gerçek ayarlarına dokunmasın.
@MainActor private func makeModel(premium: Bool = false) -> AppModel {
    let defaults = UserDefaults(suiteName: "lullo.tests.\(UUID().uuidString)")!
    let model = AppModel(entitlements: MockEntitlementService(isPremium: premium), defaults: defaults)
    model.isPresentingModal = { false }
    return model
}

@Suite @MainActor struct AppModelTests {
    @Test func limitsOpenPaywallWithContext() throws {
        let model = makeModel()
        model.startTimer(minutes: 60)
        #expect(model.paywallContext == .timerLimit)

        model.paywallContext = nil
        for id in ["rain_light", "brown", "waves"] { model.tapSound(try #require(model.catalog.sound(id: id))) }
        #expect(model.paywallContext == .layerLimit)
        #expect(model.audio.mix.layers.count == 2)
    }
}

@Suite @MainActor struct PreviewTests {
    private func lockedPreset() throws -> PresetMix { try #require(PresetMix.all.first { $0.isPremium }) }
    private func lockedSounds(_ model: AppModel) -> [Sound] { model.catalog.sounds.filter(\.isPremium) }

    @Test func lockedPresetPlaysPreviewFirstThenOpensPaywall() async throws {
        let model = makeModel()
        model.previewDuration = .milliseconds(50)
        let preset = try lockedPreset()
        model.openPreset(preset)
        #expect(model.paywallContext == nil)
        #expect(model.preview?.subject == .preset(preset))
        #expect(!model.audio.mix.layers.isEmpty)

        try await Task.sleep(for: .milliseconds(300))
        #expect(model.preview == nil)
        #expect(model.audio.mix.layers.isEmpty)
        #expect(model.paywallContext == .presetPreview)
        #expect(model.paywallSubject == .preset(preset))
    }

    @Test func lockedSoundPreviewKeepsTheUsersOwnMix() async throws {
        let model = makeModel()
        model.previewDuration = .milliseconds(50)
        model.tapSound(try #require(model.catalog.sound(id: "rain_light")))
        let sound = try #require(lockedSounds(model).first)
        model.tapSound(sound)
        #expect(model.paywallContext == nil)
        #expect(model.audio.mix.contains(sound.id))

        try await Task.sleep(for: .milliseconds(300))
        #expect(model.audio.mix.layers.map(\.soundId) == ["rain_light"])
        #expect(model.paywallContext == .soundPreview)
        #expect(model.paywallSubject == .sound(sound))
    }

    @Test func secondTapGoesStraightToPaywall() throws {
        let model = makeModel()
        let preset = try lockedPreset()
        model.openPreset(preset)
        model.finishPreview()
        model.paywallContext = nil
        model.openPreset(preset)
        #expect(model.preview == nil)
        #expect(model.paywallContext == .lockedPreset)

        model.paywallContext = nil
        let sound = try #require(lockedSounds(model).first)
        model.tapSound(sound)
        model.finishPreview()
        model.paywallContext = nil
        model.tapSound(sound)
        #expect(!model.audio.mix.contains(sound.id))
        #expect(model.paywallContext == .lockedSound)
    }

    /// Yeni bir ön dinleme, öncekinin premium sesini açık bırakmamalı.
    @Test func startingAnotherPreviewStopsThePreviousOne() throws {
        let model = makeModel()
        let sounds = lockedSounds(model)
        model.openPreset(try lockedPreset())
        model.tapSound(sounds[0])
        #expect(model.audio.mix.layers.map(\.soundId) == [sounds[0].id])
        model.tapSound(sounds[1])
        #expect(model.audio.mix.layers.map(\.soundId) == [sounds[1].id])
    }

    @Test func turningThePreviewOffDoesNotOpenPaywall() throws {
        let model = makeModel()
        let sound = try #require(lockedSounds(model).first)
        model.tapSound(sound)
        model.tapSound(sound)
        #expect(model.preview == nil)
        #expect(model.audio.mix.layers.isEmpty)
        #expect(model.paywallContext == nil)
    }

    @Test func openingAnotherMixCancelsPreviewWithoutPaywall() async throws {
        let model = makeModel()
        model.previewDuration = .milliseconds(50)
        model.openPreset(try lockedPreset())
        model.loadSavedMix([MixLayer(soundId: "rain_light", volume: 0.5)])
        try await Task.sleep(for: .milliseconds(300))
        #expect(model.preview == nil)
        #expect(model.paywallContext == nil)
        #expect(model.audio.mix.layers.count == 1)
    }

    @Test func premiumUsersNeverSeeAPreview() throws {
        let model = makeModel(premium: true)
        model.openPreset(try lockedPreset())
        #expect(model.preview == nil)
        #expect(model.paywallContext == nil)
        #expect(!model.audio.mix.layers.isEmpty)
    }

    @Test func purchaseResumesWhatOpenedThePaywall() throws {
        let entitlements = MockEntitlementService(isPremium: false)
        let model = AppModel(entitlements: entitlements, defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let sound = try #require(lockedSounds(model).first)
        model.tapSound(sound)
        model.finishPreview()
        entitlements.isPremium = true
        model.playPurchasedSubject()
        #expect(model.audio.mix.contains(sound.id))
    }
}

@Suite @MainActor struct WelcomeOfferTests {
    @Test func offerComesAfterListeningNotImmediately() async throws {
        let model = makeModel()
        model.welcomeDelay = .milliseconds(300)
        model.finishOnboarding(goals: [.focus])
        #expect(model.paywallContext == nil)
        #expect(model.primaryGoal == .focus)
        try await Task.sleep(for: .milliseconds(900))
        #expect(model.paywallContext == .onboarding)

        // Bir kez gösterilir.
        model.paywallContext = nil
        model.startWelcomeCountdown()
        try await Task.sleep(for: .milliseconds(200))
        #expect(model.paywallContext == nil)
    }

    @Test func anotherPaywallReplacesTheOffer() async throws {
        let model = makeModel()
        model.welcomeDelay = .milliseconds(100)
        model.finishOnboarding(goals: [.sleep])
        model.startTimer(minutes: 60)
        model.paywallContext = nil
        try await Task.sleep(for: .milliseconds(400))
        #expect(model.paywallContext == nil)
    }

    @Test func premiumUsersGetNoOffer() async throws {
        let model = makeModel(premium: true)
        model.welcomeDelay = .milliseconds(50)
        model.finishOnboarding(goals: [.sleep])
        try await Task.sleep(for: .milliseconds(300))
        #expect(model.paywallContext == nil)
    }
}
