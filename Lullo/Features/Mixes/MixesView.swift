import SwiftUI
import SwiftData

struct MixesView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.modelContext) private var context
    @Query(sort: \Mix.createdAt, order: .reverse) private var mixes: [Mix]

    /// Kartları iki sütuna dağıtıp farklı yüksekliklerle akıcı bir duvar oluşturur.
    private var columns: [[(offset: Int, element: PresetMix)]] {
        let all = Array(PresetMix.all.enumerated())
        return [all.filter { $0.offset.isMultiple(of: 2) }, all.filter { !$0.offset.isMultiple(of: 2) }]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                ScreenHeader(eyebrow: nil, title: Text("tab.mixes"))

                VStack(alignment: .leading, spacing: 12) {
                    Text("mixes.saved")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.cream)
                        .padding(.horizontal, 20)
                    if mixes.isEmpty {
                        Label { Text("mixes.empty") } icon: { Image(systemName: "heart") }
                            .font(.subheadline)
                            .foregroundStyle(Theme.mist.opacity(0.8))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(18)
                            .glassCard()
                            .padding(.horizontal, 20)
                    } else {
                        ScrollView(.horizontal) {
                            HStack(spacing: 10) {
                                ForEach(mixes) { mix in
                                    Button {
                                        withAnimation(Theme.spring) {
                                            model.audio.nowPlayingTitle = mix.name
                                            model.loadSavedMix(mix.layers)
                                        }
                                    } label: {
                                        Label { Text(mix.name) } icon: { Image(systemName: "heart.fill") }
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(Theme.ink)
                                            .padding(.horizontal, 18)
                                            .padding(.vertical, 12)
                                            .background(LinearGradient(colors: [Theme.cream, Theme.lavender],
                                                                       startPoint: .leading, endPoint: .trailing),
                                                        in: Capsule())
                                    }
                                    .buttonStyle(SoftPressStyle())
                                    .contextMenu {
                                        Button(role: .destructive) { context.delete(mix) } label: {
                                            Label { Text("common.delete") } icon: { Image(systemName: "trash") }
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        .scrollIndicators(.hidden)
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("mixes.presets")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.cream)
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(0..<2, id: \.self) { col in
                            VStack(spacing: 12) {
                                ForEach(columns[col], id: \.element.id) { item in
                                    Button { withAnimation(Theme.spring) { model.openPreset(item.element) } } label: {
                                        PresetCard(preset: item.element,
                                                   isLocked: item.element.isPremium && !model.entitlements.isPremium,
                                                   height: (item.offset / 2 + col).isMultiple(of: 2) ? 172 : 136)
                                    }
                                    .buttonStyle(SoftPressStyle())
                                    .softScrollTransition()
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
            }
            .padding(.bottom, 24)
            .readableWidth()
        }
        .scrollIndicators(.hidden)
        .background(NightBackground())
        .safeAreaInset(edge: .bottom) { NowPlayingBar() }
        .toolbar(.hidden, for: .navigationBar)
    }
}
