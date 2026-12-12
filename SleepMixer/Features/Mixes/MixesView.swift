import SwiftUI
import SwiftData

struct MixesView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @Query(sort: \Mix.createdAt, order: .reverse) private var mixes: [Mix]

    var body: some View {
        List {
            Section {
                if mixes.isEmpty { Text("mixes.empty").foregroundStyle(.secondary) }
                ForEach(mixes) { mix in
                    Button(mix.name) {
                        model.audio.nowPlayingTitle = mix.name
                        model.audio.load(mix.layers)
                    }
                }
                .onDelete { idx in idx.map { mixes[$0] }.forEach(context.delete) }
            } header: { Text("mixes.saved") }

            Section {
                ForEach(PresetMix.all) { preset in
                    Button { model.openPreset(preset) } label: {
                        HStack {
                            Text(preset.nameKey)
                            Spacer()
                            if preset.isPremium && !model.entitlements.isPremium {
                                Image(systemName: "lock.fill").foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            } header: { Text("mixes.presets") }
        }
        .navigationTitle(Text("tab.mixes"))
    }
}
