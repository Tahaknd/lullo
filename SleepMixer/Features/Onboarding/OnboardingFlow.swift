import SwiftUI

struct OnboardingFlow: View {
    @Environment(AppModel.self) private var model
    @AppStorage("onboardingDone") private var onboardingDone = false
    @State private var step = 0
    @State private var goals: Set<Goal> = []
    @State private var showPaywall = false

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            switch step {
            case 0:
                Text("onboarding.welcome.title").font(.largeTitle.bold()).multilineTextAlignment(.center)
                Text("onboarding.welcome.subtitle").foregroundStyle(.secondary)
            case 1:
                Text("onboarding.goal.title").font(.title.bold())
                ForEach(Goal.allCases) { goal in
                    Button {
                        if goals.contains(goal) { goals.remove(goal) } else { goals.insert(goal) }
                    } label: {
                        Label { Text(LocalizedStringResource(stringLiteral: "goal.\(goal.rawValue)")) } icon: { Image(systemName: goal.icon) }
                            .frame(maxWidth: .infinity).padding()
                            .background(goals.contains(goal) ? Color.accentColor.opacity(0.4) : .white.opacity(0.06),
                                        in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            case 2:
                Text(goals.contains(.focus) && !goals.contains(.sleep)
                     ? LocalizedStringKey("onboarding.question.focus") : "onboarding.question.sleep")
                    .font(.title2.bold()).multilineTextAlignment(.center)
                // Cevap v1'de öneriyi değiştirmez; kullanıcının kendini anlaşılmış hissetmesi için.
                ForEach(["onboarding.answer.low", "onboarding.answer.mid", "onboarding.answer.high"], id: \.self) { key in
                    Button { next() } label: {
                        Text(LocalizedStringResource(stringLiteral: key)).frame(maxWidth: .infinity).padding()
                            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
                    }.buttonStyle(.plain)
                }
            default:
                Text("onboarding.ready.title").font(.title.bold())
                Text(OnboardingRecommender.preset(for: goals).nameKey).font(.title3)
            }
            Spacer()
            if step != 2 {
                Button { next() } label: {
                    Text(step == 3 ? LocalizedStringKey("onboarding.continue_trial") : "onboarding.next")
                        .frame(maxWidth: .infinity).padding()
                }
                .buttonStyle(.borderedProminent)
                .disabled(step == 1 && goals.isEmpty)
            }
        }
        .padding(24)
        .preferredColorScheme(.dark)
        .onAppear { model.audio.load([MixLayer(soundId: "rain_light", volume: 0.4)]) }
        .sheet(isPresented: $showPaywall, onDismiss: { onboardingDone = true }) {
            PaywallSheet(context: .onboarding)
        }
    }

    private func next() {
        if step == 2 {
            let preset = OnboardingRecommender.preset(for: goals)
            model.audio.nowPlayingTitle = String(localized: preset.nameKey)
            model.audio.load(preset.layers)
        }
        if step == 3 { showPaywall = true } else { withAnimation { step += 1 } }
    }
}
