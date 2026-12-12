import Foundation

/// Ses thread'inde çağrılır: bellek ayırma, kilit, Objective-C yok.
protocol SoundGenerator {
    mutating func nextFrame() -> (Float, Float)
}

struct Xorshift32 {
    private var state: UInt32
    init(seed: UInt32) { state = seed == 0 ? 0x9E3779B9 : seed }

    /// -1...1 aralığında Float
    mutating func nextBipolar() -> Float {
        state ^= state << 13
        state ^= state >> 17
        state ^= state << 5
        return Float(state) / Float(UInt32.max) * 2 - 1
    }
}

struct WhiteNoise: SoundGenerator {
    private var rng: Xorshift32
    init(seed: UInt32 = UInt32.random(in: 1...UInt32.max)) { rng = Xorshift32(seed: seed) }

    mutating func nextFrame() -> (Float, Float) {
        let s = rng.nextBipolar() * 0.5
        return (s, s)
    }
}

/// Paul Kellet "economy" pembe gürültü filtresi
struct PinkNoise: SoundGenerator {
    private var rng: Xorshift32
    private var b0: Float = 0, b1: Float = 0, b2: Float = 0
    init(seed: UInt32 = UInt32.random(in: 1...UInt32.max)) { rng = Xorshift32(seed: seed) }

    mutating func nextFrame() -> (Float, Float) {
        let white = rng.nextBipolar()
        b0 = 0.99765 * b0 + white * 0.0990460
        b1 = 0.96300 * b1 + white * 0.2965164
        b2 = 0.57000 * b2 + white * 1.0526913
        let pink = (b0 + b1 + b2 + white * 0.1848) * 0.15
        let s = min(max(pink, -1), 1)
        return (s, s)
    }
}

/// Sızıntılı entegratör ile kahverengi (Brownian) gürültü
struct BrownNoise: SoundGenerator {
    private var rng: Xorshift32
    private var last: Float = 0
    init(seed: UInt32 = UInt32.random(in: 1...UInt32.max)) { rng = Xorshift32(seed: seed) }

    mutating func nextFrame() -> (Float, Float) {
        last = (last + 0.02 * rng.nextBipolar()) / 1.02
        let s = min(max(last * 3.5, -1), 1)
        return (s, s)
    }
}

struct BinauralTone: SoundGenerator {
    private var phaseL: Double = 0, phaseR: Double = 0
    private let incL: Double, incR: Double
    init(baseFrequency: Double, beatFrequency: Double, sampleRate: Double) {
        incL = 2 * .pi * baseFrequency / sampleRate
        incR = 2 * .pi * (baseFrequency + beatFrequency) / sampleRate
    }
    mutating func nextFrame() -> (Float, Float) {
        phaseL += incL; if phaseL > 2 * .pi { phaseL -= 2 * .pi }
        phaseR += incR; if phaseR > 2 * .pi { phaseR -= 2 * .pi }
        return (Float(sin(phaseL)) * 0.3, Float(sin(phaseR)) * 0.3)
    }
}

/// Yavaş genlik dalgalanmalı, hafif detune edilmiş sinüslerden oluşan pad (A minör akor)
struct AmbientPad: SoundGenerator {
    private let freqs: [Double] = [110, 110.6, 164.8, 220.4, 261.6]
    private var phases: [Double]
    private var lfoPhase: Double = 0
    private let sampleRate: Double

    init(sampleRate: Double) {
        self.sampleRate = sampleRate
        phases = Array(repeating: 0, count: 5)
    }

    mutating func nextFrame() -> (Float, Float) {
        var l: Double = 0, r: Double = 0
        for i in 0..<freqs.count {
            phases[i] += 2 * .pi * freqs[i] / sampleRate
            if phases[i] > 2 * .pi { phases[i] -= 2 * .pi }
            let s = sin(phases[i])
            // Sesleri stereo alana yay
            let pan = Double(i) / Double(freqs.count - 1)
            l += s * (1 - pan); r += s * pan
        }
        lfoPhase += 2 * .pi * 0.05 / sampleRate
        if lfoPhase > 2 * .pi { lfoPhase -= 2 * .pi }
        let amp = 0.08 * (0.6 + 0.4 * sin(lfoPhase))
        return (Float(l * amp), Float(r * amp))
    }
}
