import Foundation
import Observation

struct SleepTimerState: Equatable, Sendable {
    static let fadeDuration: TimeInterval = 30
    let startedAt: Date
    let duration: TimeInterval

    func remaining(at now: Date) -> TimeInterval {
        max(0, duration - now.timeIntervalSince(startedAt))
    }

    func isFinished(at now: Date) -> Bool { remaining(at: now) <= 0 }

    /// 1 = tam ses, 0 = sessiz. Son 30 saniyede doğrusal kısılma.
    func fadeMultiplier(at now: Date) -> Float {
        let r = remaining(at: now)
        return r >= Self.fadeDuration ? 1 : Float(r / Self.fadeDuration)
    }
}

/// Durumu saniyede iki kez kontrol edip ses motoruna fade/durdur komutu verir.
@MainActor @Observable
final class SleepTimer {
    private(set) var state: SleepTimerState?
    private(set) var remaining: TimeInterval = 0
    private var task: Task<Void, Never>?

    var onFade: (Float) -> Void = { _ in }
    var onFinish: () -> Void = {}

    func start(minutes: Int) {
        cancel()
        state = SleepTimerState(startedAt: .now, duration: TimeInterval(minutes * 60))
        task = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let state = self.state else { return }
                let now = Date.now
                self.remaining = state.remaining(at: now)
                self.onFade(state.fadeMultiplier(at: now))
                if state.isFinished(at: now) {
                    self.onFinish()
                    self.cancel()
                    return
                }
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
    }

    func cancel() {
        task?.cancel()
        task = nil
        state = nil
        remaining = 0
        onFade(1)
    }
}
