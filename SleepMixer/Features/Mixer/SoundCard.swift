import SwiftUI

struct SoundCard: View {
    let sound: Sound
    let isActive: Bool
    let isLocked: Bool
    let volume: Float
    let onTap: () -> Void
    let onVolume: (Float) -> Void

    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: sound.icon)
                    .font(.title)
                    .frame(maxWidth: .infinity, minHeight: 44)
                if isLocked {
                    Image(systemName: "lock.fill").font(.caption2).foregroundStyle(.secondary)
                }
            }
            Text(sound.nameKey).font(.caption).lineLimit(1)
            if isActive {
                Slider(value: Binding(get: { Double(volume) }, set: { onVolume(Float($0)) }))
                    .tint(.white)
            }
        }
        .padding(12)
        .background(isActive ? Color.accentColor.opacity(0.35) : Color.white.opacity(0.06),
                    in: RoundedRectangle(cornerRadius: 16))
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
    }
}
