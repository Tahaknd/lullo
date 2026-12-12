import SwiftUI

struct TimerSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    private let options: [Int?] = [15, 30, 45, 60, 90, 120, nil]

    var body: some View {
        NavigationStack {
            List {
                ForEach(options, id: \.self) { minutes in
                    Button {
                        model.startTimer(minutes: minutes)
                        dismiss()
                    } label: {
                        HStack {
                            if let minutes { Text("timer.minutes \(minutes)") } else { Text("timer.infinite") }
                            Spacer()
                            if model.entitlements.gate.checkTimer(minutes: minutes) != nil {
                                Image(systemName: "lock.fill").foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                if model.timer.state != nil {
                    Button(role: .destructive) { model.timer.cancel(); dismiss() } label: { Text("timer.cancel") }
                }
            }
            .navigationTitle(Text("timer.title"))
        }
    }
}
