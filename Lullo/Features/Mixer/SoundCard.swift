import SwiftUI

/// Kapsül biçimli ses balonu. Açıldığında yumuşakça genişler ve ses düzeyini içinde gösterir.
struct SoundCard: View {
    let sound: Sound
    let isActive: Bool
    let isLocked: Bool
    let volume: Float
    let onTap: () -> Void
    let onVolume: (Float) -> Void

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle().fill(isActive ? Theme.ink.opacity(0.14) : Theme.lavender.opacity(0.14))
                Image(systemName: sound.icon)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(isActive ? Theme.ink : Theme.lavender)
                    .symbolEffect(.pulse, options: .repeating, isActive: isActive)
            }
            .frame(width: 36, height: 36)

            Text(sound.nameKey)
                .font(.callout.weight(.medium))
                .foregroundStyle(isActive ? Theme.ink : Theme.cream)
                .lineLimit(1)
                .fixedSize()

            if isLocked {
                Image(systemName: "lock.fill")
                    .font(.caption2)
                    .foregroundStyle(Theme.lavender.opacity(0.8))
            }

            if isActive {
                SoftSlider(value: Binding(get: { volume }, set: onVolume))
                    .frame(width: 82)
                    .transition(.asymmetric(insertion: .scale(scale: 0.6, anchor: .leading).combined(with: .opacity),
                                            removal: .opacity))
            }
        }
        .padding(.leading, 6)
        .padding(.trailing, isActive ? 14 : 16)
        .padding(.vertical, 6)
        .background {
            Capsule(style: .continuous)
                .fill(isActive
                      ? AnyShapeStyle(LinearGradient(colors: [Theme.cream, Theme.lavender],
                                                     startPoint: .leading, endPoint: .trailing))
                      : AnyShapeStyle(Theme.glass))
                .shadow(color: isActive ? Theme.lavender.opacity(0.45) : .clear, radius: 14)
        }
        .contentShape(Capsule())
        .onTapGesture(perform: onTap)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
    }
}
