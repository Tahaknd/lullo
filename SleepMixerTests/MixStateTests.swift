import Testing
@testable import SleepMixer

@Suite struct MixStateTests {
    @Test func togglingAddsAndRemovesLayers() {
        var s = MixState()
        s.toggle("rain_light")
        #expect(s.layers == [MixLayer(soundId: "rain_light", volume: MixState.defaultVolume)])
        s.toggle("rain_light")
        #expect(s.layers.isEmpty)
    }

    @Test func setVolumeClamps() {
        var s = MixState()
        s.toggle("brown")
        s.setVolume(1.5, for: "brown")
        #expect(s.volume(for: "brown") == 1)
    }

    @Test func loadReplacesLayers() {
        var s = MixState()
        s.toggle("white")
        s.load([MixLayer(soundId: "waves", volume: 0.3)])
        #expect(s.layers.map(\.soundId) == ["waves"])
    }
}
