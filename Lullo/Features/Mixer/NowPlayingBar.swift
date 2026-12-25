import SwiftUI
import SwiftData

/// Ekranın altında süzülen "şimdi çalıyor" kartı.
struct NowPlayingBar: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @Query private var mixes: [Mix]
    @State private var showTimer = false
    @State private var showSave = false
    @State private var mixName = ""

    private var layerNames: String {
        model.audio.mix.layers
            .compactMap { model.catalog.sound(id: $0.soundId) }
            .map { String(localized: $0.nameKey) }
            .formatted(.list(type: .and, width: .narrow))
    }

    var body: some View {
        ZStack {
            if !model.audio.mix.layers.isEmpty {
                HStack(spacing: 12) {
                    Button { model.audio.togglePlayPause() } label: {
                        Image(systemName: model.audio.isPlaying ? "pause.fill" : "play.fill")
                            .font(.title3)
                            .foregroundStyle(Theme.ink)
                            .contentTransition(.symbolEffect(.replace))
                            .frame(width: 48, height: 48)
                            .background(Theme.cream, in: Circle())
                    }
                    .buttonStyle(SoftPressStyle())
                    .accessibilityLabel(Text(model.audio.isPlaying ? "accessibility.pause" : "accessibility.play"))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.preview?.subject.name ?? model.audio.nowPlayingTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.cream)
                            .lineLimit(1)
                        if let preview = model.preview {
                            HStack(spacing: 4) {
                                Text("nowplaying.preview")
                                Text("·")
                                Text(timerInterval: Date.now...max(preview.endsAt, .now), countsDown: true)
                                    .monospacedDigit()
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.lavender)
                            .lineLimit(1)
                        } else {
                            Text(layerNames)
                                .font(.caption)
                                .foregroundStyle(Theme.mist.opacity(0.8))
                                .lineLimit(1)
                                .contentTransition(.opacity)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Button { showTimer = true } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "moon.fill")
                            if model.timer.state != nil {
                                Text(Duration.seconds(model.timer.remaining), format: .time(pattern: .minuteSecond))
                                    .monospacedDigit()
                                    .contentTransition(.numericText(countsDown: true))
                            }
                        }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.lavender)
                        .padding(.horizontal, 12)
                        .frame(height: 36)
                        .background(Theme.glass, in: Capsule())
                    }
                    .buttonStyle(SoftPressStyle())
                    .accessibilityLabel(Text("timer.title"))

                    Button {
                        if let preview = model.preview {
                            // ön dinlenen premium içerik kaydedilemez
                            model.showPaywall(preview.subject.previewContext, subject: preview.subject)
                        } else if let ctx = model.entitlements.gate.checkSaveMix(existingCount: mixes.count) {
                            model.showPaywall(ctx)
                        } else { showSave = true }
                    } label: {
                        Image(systemName: "heart")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.lavender)
                            .frame(width: 36, height: 36)
                            .background(Theme.glass, in: Circle())
                    }
                    .buttonStyle(SoftPressStyle())
                    .accessibilityLabel(Text("mix.save.title"))
                }
                .padding(8)
                .padding(.trailing, 4)
                .background {
                    Capsule(style: .continuous)
                        .fill(.ultraThinMaterial)
                        .environment(\.colorScheme, .dark)
                        .overlay(Capsule(style: .continuous).fill(Theme.skyTop.opacity(0.35)))
                        .shadow(color: .black.opacity(0.35), radius: 20, y: 8)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 6)
                .readableWidth(600)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(Theme.spring, value: model.audio.mix.layers.isEmpty)
        .task {
            guard ScreenshotScene.current == .timer else { return }
            try? await Task.sleep(for: .seconds(1.5))
            showTimer = true
        }
        .sheet(isPresented: $showTimer) {
            TimerSheet()
                .presentationDetents([.height(600)])
                .presentationCornerRadius(40)
                .presentationBackground { NightBackground() }
        }
        .alert(Text("mix.save.title"), isPresented: $showSave) {
            TextField(String(localized: "mix.save.placeholder"), text: $mixName)
            Button(String(localized: "common.save")) {
                let name = mixName.isEmpty ? String(localized: "nowplaying.custom_mix") : mixName
                context.insert(Mix(name: name, layers: model.audio.mix.layers))
                model.mixSaved(layerCount: model.audio.mix.layers.count)
                model.audio.nowPlayingTitle = name
                model.audio.updateNowPlaying()
                mixName = ""
            }
            Button(String(localized: "common.cancel"), role: .cancel) {}
        }
    }
}
