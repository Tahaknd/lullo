import Testing
import Foundation
@testable import SleepMixer

@Suite struct SleepTimerTests {
    let start = Date(timeIntervalSince1970: 0)

    @Test func remainingCountsDown() {
        let s = SleepTimerState(startedAt: start, duration: 600)
        #expect(s.remaining(at: start.addingTimeInterval(100)) == 500)
        #expect(s.remaining(at: start.addingTimeInterval(700)) == 0)
    }

    @Test func fullVolumeUntilLast30Seconds() {
        let s = SleepTimerState(startedAt: start, duration: 600)
        #expect(s.fadeMultiplier(at: start.addingTimeInterval(500)) == 1)
        #expect(s.fadeMultiplier(at: start.addingTimeInterval(585)) == 0.5)
        #expect(s.fadeMultiplier(at: start.addingTimeInterval(600)) == 0)
    }

    @Test func finishesAtDuration() {
        let s = SleepTimerState(startedAt: start, duration: 600)
        #expect(!s.isFinished(at: start.addingTimeInterval(599)))
        #expect(s.isFinished(at: start.addingTimeInterval(600)))
    }
}
