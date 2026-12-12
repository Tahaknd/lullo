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
