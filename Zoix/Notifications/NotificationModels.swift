import Foundation

/// Identifiers for the local notifications Zoix schedules on the device.
enum ZoixNotificationID {
    static let prefix = "zoix."
    static let dailyReminder = "zoix.daily-reminder"
    static let streakAlert = "zoix.streak-alert"
    static let motivational = "zoix.motivational"

    static let known = [dailyReminder, streakAlert, motivational]

    static func isOwned(_ identifier: String) -> Bool {
        identifier.hasPrefix(prefix)
    }
}

enum NotificationAuthorization: Equatable, Sendable {
    case notDetermined
    case denied
    case authorized
    case provisional
    case ephemeral

    var allowsScheduling: Bool {
        switch self {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined, .denied:
            return false
        }
    }
}

/// Choices stored on the device. Nothing here is sent off the phone.
struct NotificationSettings: Codable, Equatable, Sendable {
    var masterEnabled: Bool
    /// The daily writing reminder. Gated by `masterEnabled` and permission.
    var dailyReminderEnabled: Bool
    /// Evening "don't break your streak" alert. Same gate.
    var streakAlertsEnabled: Bool
    /// Optional gentle lines. Off unless the user turns them on.
    var motivationalEnabled: Bool
    var reminderHour: Int
    var reminderMinute: Int
    var hasSeenExplainer: Bool

    static let defaultHour = 18
    static let defaultMinute = 0

    static let `default` = NotificationSettings(
        masterEnabled: false,
        dailyReminderEnabled: true,
        streakAlertsEnabled: true,
        motivationalEnabled: false,
        reminderHour: defaultHour,
        reminderMinute: defaultMinute,
        hasSeenExplainer: false
    )

    func sanitized() -> NotificationSettings {
        var copy = self
        copy.reminderHour = min(max(reminderHour, 0), 23)
        copy.reminderMinute = min(max(reminderMinute, 0), 59)
        return copy
    }
}

/// Consecutive local days the app was opened. A missed day resets the count.
struct StreakRecord: Codable, Equatable, Sendable {
    var count: Int
    /// `yyyy-MM-dd` in the user's calendar, not the Pacific word-of-the-day key.
    var lastOpenDayKey: String?

    static let empty = StreakRecord(count: 0, lastOpenDayKey: nil)

    func sanitized() -> StreakRecord {
        StreakRecord(count: max(count, 0), lastOpenDayKey: lastOpenDayKey)
    }
}

/// A local notification the scheduler wants pending. The system client turns this into a calendar trigger.
struct ScheduledLocalNotification: Equatable, Sendable {
    var identifier: String
    var title: String
    var body: String
    var hour: Int
    var minute: Int
    /// Daily reminder repeats. Streak and encouragement are one-shot so the text can change.
    var repeats: Bool
    var year: Int?
    var month: Int?
    var day: Int?

    /// Hour and minute are local time. Year, month, and day are set only for a one-shot alert.
    func dateComponents(calendar: Calendar) -> DateComponents {
        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.hour = hour
        components.minute = minute
        if let year, let month, let day {
            components.year = year
            components.month = month
            components.day = day
        }
        return components
    }
}

enum LocalDayKey {
    static func string(for date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}

/// Wording for reminders. The app has no writing editor, so the daily reminder
/// points at Mot du jour and Updates, which is the practice Zoix actually offers.
enum NotificationCopy {
    static let dailyTitle = "Daily writing reminder"
    static let dailyBody = "Read today's French word in Mot du jour, and see what's new in Updates."

    static let streakTitle = "Don't break your streak"

    static func streakBody(count: Int) -> String {
        let days = count == 1 ? "1 day" : "\(max(count, 0)) days"
        return "You have opened Zoix \(days) in a row. Open the app today to keep it going."
    }

    static let motivationalTitle = "A note from Zoix"

    static let motivationalLines = [
        "Today's French word is enough for one small visit.",
        "You can read one new page in Updates and stop there.",
        "Mot du jour is one word. That can be the whole visit.",
        "A short visit still counts. Open the word, or the updates.",
        "Nothing here needs to be finished. Look at today's word when you want to.",
        "The day's writing can wait in Updates until you are ready to read.",
        "One French word is a complete stop for today."
    ]

    static func motivationalLine(for date: Date, calendar: Calendar) -> String {
        guard !motivationalLines.isEmpty else { return "" }
        let year = calendar.component(.year, from: date)
        let day = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        let index = (year * 366 + day) % motivationalLines.count
        return motivationalLines[index]
    }

    static let masterFooter = "Local reminders are scheduled on this device. If notifications are allowed, Zoix can also show an occasional message from the foundation. The streak count and the reminder time stay on this device."
    static let timeFooter = "6:00 PM is the starting time. The daily reminder, the streak alert, and encouragement all use this time."
    static let dailyFooter = "Zoix has no writing editor. This reminder repeats every day and points you to today's French word and the new writing in Updates."
    static let streakFooter = "Counted on this device from the days you open Zoix. After you open the app, the alert moves to the next day, so it does not fire on a day you already visited. Missing a day starts the count over the next time you open the app."
    static let motivationalFooter = "A short, gentle line, at most once a day. Off unless you turn this on. These notes are not medical or clinical messages."
    static let deniedExplanation = "Notifications are off for Zoix in iOS Settings. Zoix cannot show reminders until they are allowed there. The reminders themselves still stay on this device."

    static let explainerIntro = "Zoix can remind you on this device. These reminders are optional. The Adaptive Philosophy Foundation may also send an occasional message. You can turn notifications off later."
    static let explainerDailyTitle = "Daily writing reminder"
    static let explainerDailyBody = "At a time you choose. 6:00 PM is the start. It tells you to read today's French word in Mot du jour and to see what's new in Updates. Zoix does not include a writing editor."
    static let explainerStreakTitle = "Streak"
    static let explainerStreakBody = "Zoix counts consecutive days you open the app. If you have not opened it by the reminder time, a notification can say not to break the streak. Opening the app moves that alert to a later day."
    static let explainerEncouragementTitle = "Encouragement"
    static let explainerEncouragementBody = "A short, gentle line, at most once a day. This stays off unless you turn it on in Settings. These lines are not medical or clinical advice."
    static let explainerFoundationTitle = "Messages from the foundation"
    static let explainerFoundationBody = "An occasional note, such as a new page. If you allow notifications, this device can receive it. A message can open a page in the app, or switch to Home, Updates, or Mot du jour. Local reminders still stay on this device."
    static let explainerClosing = "You can change any of this later from the gear on Home. Allow asks iOS for permission next. Not now leaves notifications off."
    static let foundationFooter = "Optional. Sign in with Google if you want a message addressed to the email on that account. Without an account, a message sent to everyone can still arrive here. Zoix does not include an analytics kit."
    static let foundationUnavailableFooter = "This build does not include the Firebase configuration file, so Sign in with Google is off. Local reminders still work on this device."
}
