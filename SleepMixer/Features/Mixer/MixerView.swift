import SwiftUI

struct MixerView: View {
    @Environment(AppModel.self) private var model
    private let columns = [GridItem(.adaptive(minimum: 100), spacing: 12)]

    var body: some View {
        ScrollView {
            ForEach(SoundCategory.allCases) { category in
                VStack(alignment: .leading) {
                    Text(category.titleKey).font(.headline).padding(.horizontal)
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(model.catalog.sounds(in: category)) { sound in
                            SoundCard(
                                sound: sound,
                                isActive: model.audio.mix.contains(sound.id),
                                isLocked: sound.isPremium && !model.entitlements.isPremium,
                                volume: model.audio.mix.volume(for: sound.id) ?? 0,
                                onTap: { model.tapSound(sound) },
                                onVolume: { model.audio.setVolume($0, for: sound.id) }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom)
            }
        }
        .safeAreaInset(edge: .bottom) { NowPlayingBar() }
        .navigationTitle(Text("tab.mixer"))
    }
}
