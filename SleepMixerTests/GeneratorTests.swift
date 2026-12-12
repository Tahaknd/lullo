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

    @Test func pinkNoiseIsBoundedAndAudible() {
        var g = PinkNoise(seed: 7)
        assertSane(&g)
    }

    @Test func brownNoiseIsBoundedAndAudible() {
        var g = BrownNoise(seed: 7)
        assertSane(&g)
    }

    @Test func brownNoiseIsSmootherThanWhite() {
        // Kahverengi gürültüde ardışık örnekler arası fark çok daha küçüktür
        var w = WhiteNoise(seed: 1), b = BrownNoise(seed: 1)
        var dw: Float = 0, db: Float = 0
        var pw = w.nextFrame().0, pb = b.nextFrame().0
        for _ in 0..<10_000 {
            let nw = w.nextFrame().0, nb = b.nextFrame().0
            dw += abs(nw - pw); db += abs(nb - pb)
            pw = nw; pb = nb
        }
        #expect(db < dw / 5)
    }

    @Test func binauralChannelsDiffer() {
        var g = BinauralTone(baseFrequency: 200, beatFrequency: 10, sampleRate: 44_100)
        assertSane(&g)
        var differs = false
        for _ in 0..<44_100 { let (l, r) = g.nextFrame(); if abs(l - r) > 0.01 { differs = true } }
        #expect(differs)
    }

    @Test func ambientPadIsBoundedAndAudible() {
        var g = AmbientPad(sampleRate: 44_100)
        assertSane(&g)
    }
}
