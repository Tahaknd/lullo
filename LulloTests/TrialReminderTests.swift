import Testing
import Foundation
@testable import Lullo

@Suite struct TrialReminderTests {
    @Test func remindsOneDayBeforeTrialEnds() {
        let start = Date(timeIntervalSince1970: 0)
        #expect(TrialReminder.fireDate(trialStart: start, trialDays: 3) == start.addingTimeInterval(2 * 86_400))
    }
}
