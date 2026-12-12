import Testing
@testable import SleepMixer

@Suite struct GeneratorTests {
    func assertSane<G: SoundGenerator>(_ gen: inout G, samples: Int = 100_000) {
        var sumSq: Double = 0
        for _ in 0..<samples {
            let (l, r) = gen.nextFrame()
            #expect(l.isFinite && r.isFinite)
            #expect(abs(l) <= 1 && abs(r) <= 1)
            sumSq += Double(l * l)
        }
        // Sessiz olmamalı
        #expect(sumSq / Double(samples) > 0.0001)
    }

    @Test func whiteNoiseIsBoundedAndAudible() {
        var g = WhiteNoise(seed: 42)
        assertSane(&g)
    }
}
