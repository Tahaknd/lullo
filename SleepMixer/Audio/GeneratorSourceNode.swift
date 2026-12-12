import AVFoundation

/// Üreteci ses thread'inde çalıştıran AVAudioSourceNode fabrikası.
enum GeneratorSourceNode {
    static func make(_ type: GeneratorType, format: AVAudioFormat) -> AVAudioSourceNode {
        let sr = format.sampleRate
        return switch type {
        case .white: node(WhiteNoise(), format: format)
        case .pink: node(PinkNoise(), format: format)
        case .brown: node(BrownNoise(), format: format)
        case .binauralAlpha: node(BinauralTone(baseFrequency: 200, beatFrequency: 10, sampleRate: sr), format: format)
        case .binauralTheta: node(BinauralTone(baseFrequency: 180, beatFrequency: 6, sampleRate: sr), format: format)
        case .ambientPad: node(AmbientPad(sampleRate: sr), format: format)
        }
    }

    /// Generic: her üreteç tipi için ayrı, statik çağrılı closure (existential yok).
    private static func node<G: SoundGenerator>(_ generator: G, format: AVAudioFormat) -> AVAudioSourceNode {
        var gen = generator
        return AVAudioSourceNode(format: format) { _, _, frameCount, abl -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(abl)
            for frame in 0..<Int(frameCount) {
                let (l, r) = gen.nextFrame()
                buffers[0].mData?.assumingMemoryBound(to: Float.self)[frame] = l
                if buffers.count > 1 {
                    buffers[1].mData?.assumingMemoryBound(to: Float.self)[frame] = r
                }
            }
            return noErr
        }
    }
}
