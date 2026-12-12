import SwiftUI
import SwiftData

struct NowPlayingBar: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @Query private var mixes: [Mix]
    @State private var showTimer = false
    @State private var showSave = false
    @State private var mixName = ""

    var body: some View {
        if !model.audio.mix.layers.isEmpty {
            HStack(spacing: 20) {
                Button { model.audio.togglePlayPause() } label: {
                    Image(systemName: model.audio.isPlaying ? "pause.fill" : "play.fill").font(.title2)
                }
                Text("nowplaying.layers \(model.audio.mix.layers.count)").font(.subheadline)
                Spacer()
                Button { showTimer = true } label: {
                    if model.timer.state != nil {
                        Text(Duration.seconds(model.timer.remaining), format: .time(pattern: .minuteSecond))
                            .monospacedDigit()
                    } else {
                        Image(systemName: "timer")
                    }
                }
                Button {
                    if let ctx = model.entitlements.gate.checkSaveMix(existingCount: mixes.count) {
                        model.paywallContext = ctx
                    } else { showSave = true }
                } label: { Image(systemName: "square.and.arrow.down") }
            }
            .padding()
            .background(.ultraThinMaterial, in: Capsule())
            .padding(.horizontal)
            .sheet(isPresented: $showTimer) { TimerSheet().presentationDetents([.medium]) }
            .alert(Text("mix.save.title"), isPresented: $showSave) {
                TextField(String(localized: "mix.save.placeholder"), text: $mixName)
                Button(String(localized: "common.save")) {
                    context.insert(Mix(name: mixName.isEmpty ? String(localized: "nowplaying.custom_mix") : mixName,
                                       layers: model.audio.mix.layers))
                    mixName = ""
                }
                Button(String(localized: "common.cancel"), role: .cancel) {}
            }
        }
    }
}
