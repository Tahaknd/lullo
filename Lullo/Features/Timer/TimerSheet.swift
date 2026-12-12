import SwiftUI

struct TimerSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    private let options: [Int] = [15, 30, 45, 60, 90, 120]

    private var progress: Double {
        guard let state = model.timer.state, state.duration > 0 else { return 0 }
        return model.timer.remaining / state.duration
    }

    var body: some View {
        VStack(spacing: 28) {
            Text("timer.title")
                .font(.headline)
                .foregroundStyle(Theme.lavender)
                .padding(.top, 28)

            ZStack {
                Circle().stroke(Theme.glass, lineWidth: 10)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(LinearGradient(colors: [Theme.cream, Theme.lavender], startPoint: .top, endPoint: .bottom),
                            style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: Theme.lavender.opacity(0.5), radius: 12)
                    .animation(.linear(duration: 0.5), value: progress)
                if model.timer.state != nil {
                    Text(Duration.seconds(model.timer.remaining), format: .time(pattern: .minuteSecond))
                        .font(.system(size: 52, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Theme.cream)
                        .contentTransition(.numericText(countsDown: true))
                } else {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 54))
                        .foregroundStyle(Theme.cream)
                        .symbolEffect(.pulse, options: .repeating)
                }
            }
            .frame(width: 210, height: 210)

            VStack(spacing: 10) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(options, id: \.self) { minutes in
                        option(minutes) { Text("timer.minutes \(minutes)") }
                    }
                }
                option(nil) { Text("timer.infinite") }
            }
            .padding(.horizontal, 22)

            Label { Text("timer.fade_hint") } icon: { Image(systemName: "speaker.wave.1") }
                .font(.footnote)
                .foregroundStyle(Theme.mist.opacity(0.8))

            if model.timer.state != nil {
                Button(role: .destructive) { model.timer.cancel(); dismiss() } label: {
                    Text("timer.cancel")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.cream.opacity(0.8))
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Theme.glass, in: Capsule())
                }
                .buttonStyle(SoftPressStyle())
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }

    private func option(_ minutes: Int?, @ViewBuilder label: () -> Text) -> some View {
        let locked = model.entitlements.gate.checkTimer(minutes: minutes) != nil
        return Button {
            model.startTimer(minutes: minutes)
            dismiss()
        } label: {
            HStack(spacing: 5) {
                label()
                if locked { Image(systemName: "lock.fill").font(.caption2) }
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Theme.cream)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.glass, in: Capsule())
        }
        .buttonStyle(SoftPressStyle())
    }
}
