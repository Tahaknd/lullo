import SwiftUI

struct OnboardingFlow: View {
    @Environment(AppModel.self) private var model
    @AppStorage("onboardingDone") private var onboardingDone = false
    @State private var step = 0
    @State private var goals: Set<Goal> = []
    @State private var showPaywall = false

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Group {
                switch step {
                case 0:
                    VStack(spacing: 18) {
                        Image(systemName: "moon.stars.fill")
                            .font(.system(size: 64))
                            .foregroundStyle(Theme.cream)
                            .symbolEffect(.pulse, options: .repeating)
                        Text("onboarding.welcome.title")
                            .font(.largeTitle.weight(.semibold))
                            .foregroundStyle(Theme.cream)
                            .multilineTextAlignment(.center)
                        Text("onboarding.welcome.subtitle")
                            .foregroundStyle(Theme.mist.opacity(0.85))
                            .multilineTextAlignment(.center)
                    }
                case 1:
                    VStack(spacing: 22) {
                        title("onboarding.goal.title")
                        FlowLayout(spacing: 10, lineSpacing: 12, centered: true) {
                            ForEach(Goal.allCases) { goal in
                                let isOn = goals.contains(goal)
                                Button {
                                    withAnimation(Theme.spring) {
                                        if isOn { goals.remove(goal) } else { goals.insert(goal) }
                                    }
                                } label: {
                                    Label { Text(LocalizedStringResource(stringLiteral: "goal.\(goal.rawValue)")) }
                                        icon: { Image(systemName: goal.icon) }
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(isOn ? Theme.ink : Theme.cream)
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 15)
                                        .background(isOn ? AnyShapeStyle(LinearGradient(colors: [Theme.cream, Theme.lavender],
                                                                                         startPoint: .leading, endPoint: .trailing))
                                                         : AnyShapeStyle(Theme.glass),
                                                    in: Capsule())
                                }
                                .buttonStyle(SoftPressStyle())
                            }
                        }
                    }
                case 2:
                    VStack(spacing: 14) {
                        title(goals.contains(.focus) && !goals.contains(.sleep)
                              ? "onboarding.question.focus" : "onboarding.question.sleep")
                            .padding(.bottom, 8)
                        // Cevap v1'de öneriyi değiştirmez; kullanıcının kendini anlaşılmış hissetmesi için.
                        ForEach(["onboarding.answer.low", "onboarding.answer.mid", "onboarding.answer.high"], id: \.self) { key in
                            Button { next() } label: {
                                Text(LocalizedStringResource(stringLiteral: key))
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(Theme.cream)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 17)
                                    .background(Theme.glass, in: Capsule())
                            }
                            .buttonStyle(SoftPressStyle())
                        }
                    }
                default:
                    let preset = OnboardingRecommender.preset(for: goals)
                    VStack(spacing: 20) {
                        title("onboarding.ready.title")
                        PresetCard(preset: preset, isLocked: false, width: 240, height: 150)
                            .shadow(color: Theme.lavender.opacity(0.35), radius: 24)
                    }
                }
            }
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                    removal: .move(edge: .leading).combined(with: .opacity)))
            .id(step)
            Spacer()
            if step != 2 {
                Button { next() } label: {
                    Text(step == 3 && !model.entitlements.isPremium
                         ? LocalizedStringKey("onboarding.continue_trial") : "onboarding.next")
                }
                .buttonStyle(CreamButtonStyle())
                .opacity(step == 1 && goals.isEmpty ? 0.4 : 1)
                .disabled(step == 1 && goals.isEmpty)
            }
            PageDots(count: 4, index: step)
        }
        .padding(24)
        .readableWidth(560)
        .background(NightBackground())
        .fontDesign(.rounded)
        .preferredColorScheme(.dark)
        .onAppear { model.audio.load([MixLayer(soundId: "rain_light", volume: 0.4)]) }
        .onChange(of: step, initial: true) { _, step in
            Analytics.track(.onboardingStepViewed, ["step": step])
        }
        .fullScreenCover(isPresented: $showPaywall, onDismiss: {
            model.paywallDismissed()
            onboardingDone = true
        }) {
            PaywallSheet(context: .onboarding).environment(model)
        }
    }

    private func title(_ key: LocalizedStringKey) -> some View {
        Text(key)
            .font(.title.weight(.semibold))
            .foregroundStyle(Theme.cream)
            .multilineTextAlignment(.center)
    }

    private func next() {
        if step == 2 {
            let preset = OnboardingRecommender.preset(for: goals)
            model.audio.nowPlayingTitle = String(localized: preset.nameKey)
            model.audio.load(preset.layers)
        }
        if step == 3 {
            Analytics.track(.onboardingCompleted, ["goals": goals.map(\.rawValue).sorted()])
            // Zaten premium olana (ör. yeniden yükleyen Lifetime sahibi) satış ekranı gösterme.
            if model.entitlements.isPremium { onboardingDone = true } else { showPaywall = true }
        } else { withAnimation(Theme.spring) { step += 1 } }
    }
}

private struct PageDots: View {
    let count: Int
    let index: Int
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == index ? Theme.cream : Theme.lavender.opacity(0.3))
                    .frame(width: i == index ? 22 : 7, height: 7)
            }
        }
        .animation(Theme.spring, value: index)
        .accessibilityHidden(true)
    }
}
