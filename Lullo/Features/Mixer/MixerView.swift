import SwiftUI

struct MixerView: View {
    @Environment(AppModel.self) private var model
    @State private var focusedCategory: SoundCategory?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    ScreenHeader(eyebrow: Text(Greeting.current), title: Text("mixer.headline"))

                    PresetCarousel()

                    CategoryChips(selected: focusedCategory) { category in
                        focusedCategory = category
                        withAnimation(Theme.spring) { proxy.scrollTo(category, anchor: .top) }
                    }

                    ForEach(SoundCategory.allCases) { category in
                        VStack(alignment: .leading, spacing: 14) {
                            Text(category.titleKey)
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(Theme.cream)
                            FlowLayout(spacing: 10, lineSpacing: 12) {
                                ForEach(model.catalog.sounds(in: category)) { sound in
                                    SoundCard(
                                        sound: sound,
                                        isActive: model.audio.mix.contains(sound.id),
                                        isLocked: sound.isPremium && !model.entitlements.isPremium,
                                        volume: model.audio.mix.volume(for: sound.id) ?? 0,
                                        onTap: { withAnimation(Theme.spring) { model.tapSound(sound) } },
                                        onVolume: { model.audio.setVolume($0, for: sound.id) }
                                    )
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .id(category)
                        .softScrollTransition()
                    }
                }
                .padding(.bottom, 24)
                .readableWidth()
            }
            .scrollIndicators(.hidden)
            .task {
                guard ScreenshotScene.current == .sounds else { return }
                try? await Task.sleep(for: .seconds(1))
                proxy.scrollTo(SoundCategory.water, anchor: .top)
            }
        }
        .background(NightBackground())
        .safeAreaInset(edge: .bottom) { NowPlayingBar() }
        .toolbar(.hidden, for: .navigationBar)
    }
}

/// Günün saatine göre selamlama.
enum Greeting {
    static var current: LocalizedStringKey {
        switch Calendar.current.component(.hour, from: .now) {
        case 5..<12: "greeting.morning"
        case 12..<17: "greeting.afternoon"
        case 17..<22: "greeting.evening"
        default: "greeting.night"
        }
    }
}

/// Kategorilere yumuşak kaydırma yapan kapsül düğmeler.
private struct CategoryChips: View {
    let selected: SoundCategory?
    let onSelect: (SoundCategory) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(SoundCategory.allCases) { category in
                    let isOn = selected == category
                    Button { onSelect(category) } label: {
                        Text(category.titleKey)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(isOn ? Theme.ink : Theme.mist)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(isOn ? AnyShapeStyle(Theme.cream) : AnyShapeStyle(Theme.glass), in: Capsule())
                    }
                    .buttonStyle(SoftPressStyle())
                }
            }
            .padding(.horizontal, 20)
        }
        .scrollIndicators(.hidden)
    }
}

/// Yatay akan hazır miks kartları.
private struct PresetCarousel: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("mixer.tonight")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.cream)
                .padding(.horizontal, 20)
            ScrollView(.horizontal) {
                LazyHStack(spacing: 14) {
                    ForEach(PresetMix.all) { preset in
                        Button { withAnimation(Theme.spring) { model.openPreset(preset) } } label: {
                            PresetCard(preset: preset,
                                       isLocked: preset.isPremium && !model.entitlements.isPremium,
                                       width: 168, height: 118)
                        }
                        .buttonStyle(SoftPressStyle())
                        .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                            content.scaleEffect(phase.isIdentity ? 1 : 0.9).opacity(phase.isIdentity ? 1 : 0.6)
                        }
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, 20, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
        }
    }
}

/// Yumuşak gradyanlı miks kartı (Mikser ve Miksler ekranlarında ortak).
struct PresetCard: View {
    @Environment(AppModel.self) private var model
    let preset: PresetMix
    let isLocked: Bool
    var width: CGFloat? = nil
    let height: CGFloat

    var body: some View {
        let icons = preset.layers.compactMap { model.catalog.sound(id: $0.soundId)?.icon }
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: -6) {
                ForEach(Array(icons.prefix(3).enumerated()), id: \.offset) { _, icon in
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.cream)
                        .frame(width: 30, height: 30)
                        .background(.white.opacity(0.16), in: Circle())
                }
                Spacer()
                if isLocked {
                    Image(systemName: "lock.fill").font(.caption).foregroundStyle(Theme.cream.opacity(0.8))
                }
            }
            Spacer(minLength: 0)
            Text(preset.nameKey)
                .font(.headline)
                .foregroundStyle(Theme.cream)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .padding(16)
        .frame(width: width, height: height, alignment: .topLeading)
        .frame(maxWidth: width == nil ? .infinity : nil)
        .background(Theme.gradient(for: preset.id), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(.white.opacity(0.08)))
    }
}
