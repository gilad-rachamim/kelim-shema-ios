import Foundation
import UserNotifications

enum Reminder {
    static let ids = ["shema-night"] + (1...7).map { "shema-night-\($0)" }

    /// Calendar weekdays (1 = Sunday) on which to ring. Friday night is skipped on request;
    /// a time after midnight belongs to the previous evening, so then it is Saturday's small hours.
    static func weekdays(hour: Int, skipFriday: Bool) -> [Int] {
        guard skipFriday else { return Array(1...7) }
        let friday = hour < 5 ? 7 : 6
        return (1...7).filter { $0 != friday }
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    /// Returns false when the user has not allowed notifications.
    static func schedule(minutes: Int, skipFriday: Bool) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        cancel()
        guard granted else { return false }
        let content = UNMutableNotificationContent()
        content.title = "לפני שנרדמים"
        content.body = "הגיע הזמן לקריאת שמע שעל המיטה"
        content.sound = .default
        for day in weekdays(hour: minutes / 60, skipFriday: skipFriday) {
            var parts = DateComponents()
            parts.weekday = day
            parts.hour = minutes / 60
            parts.minute = minutes % 60
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: true)
            try? await center.add(UNNotificationRequest(identifier: "shema-night-\(day)", content: content, trigger: trigger))
        }
        return true
    }
}
