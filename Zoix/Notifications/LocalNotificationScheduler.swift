import Foundation

/// Decides which local notifications should be pending, then replaces Zoix's pending requests.
struct LocalNotificationScheduler {
    private let center: NotificationCenterClient

    init(center: NotificationCenterClient) {
        self.center = center
    }

    func reschedule(
        settings: NotificationSettings,
        streak: StreakRecord,
        now: Date,
        calendar: Calendar
    ) async {
        let status = await center.authorizationStatus()
        let desired = NotificationPlanner.requests(
            settings: settings,
            streak: streak,
            now: now,
            calendar: calendar,
            authorization: status
        )
        let pending = await center.pendingRequests()
        var identifiers = Set(pending.map(\.identifier).filter(ZoixNotificationID.isOwned))
        identifiers.formUnion(ZoixNotificationID.known)
        await center.removePendingRequests(withIdentifiers: Array(identifiers))
        for notification in desired {
            do {
                try await center.add(notification)
            } catch {
                continue
            }
        }
    }
}

/// Pure scheduling rules. The service applies the result to the notification center.
enum NotificationPlanner {
    static func requests(
        settings: NotificationSettings,
        streak: StreakRecord,
        now: Date,
        calendar: Calendar,
        authorization: NotificationAuthorization
    ) -> [ScheduledLocalNotification] {
        let settings = settings.sanitized()
        guard settings.masterEnabled, authorization.allowsScheduling else {
            return []
        }
        var requests: [ScheduledLocalNotification] = []
        if settings.dailyReminderEnabled {
            requests.append(dailyReminder(settings))
        }
        if settings.streakAlertsEnabled, let streakAlert = streakAlert(settings: settings, streak: streak, now: now, calendar: calendar) {
            requests.append(streakAlert)
        }
        if settings.motivationalEnabled {
            requests.append(contentsOf: motivational(settings: settings, now: now, calendar: calendar))
        }
        return requests
    }

    private static func dailyReminder(_ settings: NotificationSettings) -> ScheduledLocalNotification {
        ScheduledLocalNotification(
            identifier: ZoixNotificationID.dailyReminder,
            title: NotificationCopy.dailyTitle,
            body: NotificationCopy.dailyBody,
            hour: settings.reminderHour,
            minute: settings.reminderMinute,
            repeats: true,
            year: nil,
            month: nil,
            day: nil
        )
    }

    /// The alert protects a streak that already exists.
    /// Opening the app today schedules tomorrow, so today does not also fire.
    /// If today has not been opened and the evening slot is still ahead, schedule today.
    /// That repairs a missing request. Once the slot has passed, the day is already missed.
    private static func streakAlert(
        settings: NotificationSettings,
        streak: StreakRecord,
        now: Date,
        calendar: Calendar
    ) -> ScheduledLocalNotification? {
        guard streak.count >= 1, let lastOpen = streak.lastOpenDayKey else {
            return nil
        }
        let today = LocalDayKey.string(for: now, calendar: calendar)
        let openedToday = lastOpen == today
        guard let fireDay = streakFireDay(openedToday: openedToday, now: now, settings: settings, calendar: calendar) else {
            return nil
        }
        return dated(
            identifier: ZoixNotificationID.streakAlert,
            title: NotificationCopy.streakTitle,
            body: NotificationCopy.streakBody(count: streak.count),
            settings: settings,
            day: fireDay,
            calendar: calendar
        )
    }

    /// One note per day for the coming week. The trigger does not repeat, so each day can use a different line.
    /// Rescheduling replaces the set. Nothing stacks a second note onto the same day.
    private static let motivationalDays = 7

    private static func motivational(
        settings: NotificationSettings,
        now: Date,
        calendar: Calendar
    ) -> [ScheduledLocalNotification] {
        guard var fireDay = upcomingDay(now: now, settings: settings, calendar: calendar, includeToday: true) else {
            return []
        }
        var notes: [ScheduledLocalNotification] = []
        for _ in 0..<motivationalDays {
            let key = LocalDayKey.string(for: fireDay, calendar: calendar)
            notes.append(dated(
                identifier: "\(ZoixNotificationID.motivational).\(key)",
                title: NotificationCopy.motivationalTitle,
                body: NotificationCopy.motivationalLine(for: fireDay, calendar: calendar),
                settings: settings,
                day: fireDay,
                calendar: calendar
            ))
            guard let next = calendar.date(byAdding: .day, value: 1, to: fireDay) else { break }
            fireDay = next
        }
        return notes
    }

    private static func streakFireDay(
        openedToday: Bool,
        now: Date,
        settings: NotificationSettings,
        calendar: Calendar
    ) -> Date? {
        if openedToday {
            return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
        }
        guard let todayAt = date(on: now, hour: settings.reminderHour, minute: settings.reminderMinute, calendar: calendar),
              todayAt > now else {
            return nil
        }
        return calendar.startOfDay(for: now)
    }

    private static func upcomingDay(
        now: Date,
        settings: NotificationSettings,
        calendar: Calendar,
        includeToday: Bool
    ) -> Date? {
        if includeToday,
           let todayAt = date(on: now, hour: settings.reminderHour, minute: settings.reminderMinute, calendar: calendar),
           todayAt > now {
            return calendar.startOfDay(for: now)
        }
        return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
    }

    private static func dated(
        identifier: String,
        title: String,
        body: String,
        settings: NotificationSettings,
        day: Date,
        calendar: Calendar
    ) -> ScheduledLocalNotification {
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        return ScheduledLocalNotification(
            identifier: identifier,
            title: title,
            body: body,
            hour: settings.reminderHour,
            minute: settings.reminderMinute,
            repeats: false,
            year: parts.year,
            month: parts.month,
            day: parts.day
        )
    }

    private static func date(on day: Date, hour: Int, minute: Int, calendar: Calendar) -> Date? {
        var parts = calendar.dateComponents([.year, .month, .day], from: day)
        parts.hour = hour
        parts.minute = minute
        parts.second = 0
        return calendar.date(from: parts)
    }
}
