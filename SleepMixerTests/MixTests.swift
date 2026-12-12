import Testing
import SwiftData
import Foundation
@testable import SleepMixer

@Suite struct MixTests {
    @MainActor @Test func savesAndLoadsMix() throws {
        let container = try ModelContainer(for: Mix.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let ctx = container.mainContext
        ctx.insert(Mix(name: "Gece", layers: [MixLayer(soundId: "rain_light", volume: 0.7)]))
        try ctx.save()

        let mixes = try ctx.fetch(FetchDescriptor<Mix>())
        #expect(mixes.count == 1)
        #expect(mixes[0].layers == [MixLayer(soundId: "rain_light", volume: 0.7)])
    }

    @Test func presetsReferenceExistingSounds() throws {
        let catalog = try SoundCatalog.bundled()
        for preset in PresetMix.all {
            for layer in preset.layers {
                #expect(catalog.sound(id: layer.soundId) != nil, "\(preset.id) -> \(layer.soundId)")
            }
        }
        #expect(PresetMix.all.count >= 10)
    }

    @Test func freePresetsUseOnlyFreeSounds() throws {
        let catalog = try SoundCatalog.bundled()
        for preset in PresetMix.all where !preset.isPremium {
            #expect(preset.layers.count <= FeatureGate.freeMaxLayers)
            #expect(preset.layers.allSatisfy { catalog.sound(id: $0.soundId)?.isPremium == false })
        }
    }
}
