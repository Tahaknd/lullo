import Foundation
import UserNotifications

enum TrialReminder {
    static func fireDate(trialStart: Date, trialDays: Int) -> Date {
        trialStart.addingTimeInterval(TimeInterval((trialDays - 1) * 86_400))
    }

    static func schedule(trialStart: Date = .now, trialDays: Int = 3) async {
        let center = UNUserNotificationCenter.current()
        guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return }
        let content = UNMutableNotificationContent()
        content.title = String(localized: "reminder.trial.title")
        content.body = String(localized: "reminder.trial.body")
        let interval = fireDate(trialStart: trialStart, trialDays: trialDays).timeIntervalSinceNow
        guard interval > 0 else { return }
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: "trial-reminder", content: content, trigger: trigger))
    }
}
