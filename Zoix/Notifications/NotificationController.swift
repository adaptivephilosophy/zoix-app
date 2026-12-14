import Foundation
import Observation

/// Settings, the on-device streak, and the permission gate for local reminders.
@MainActor
@Observable
final class NotificationController {
    private(set) var settings: NotificationSettings
    private(set) var streak: StreakRecord
    private(set) var authorization: NotificationAuthorization

    private let center: NotificationCenterClient
    private let scheduler: LocalNotificationScheduler
    private let defaults: UserDefaults
    private let clock: ZoixClock
    private let streakTracker: StreakTracker
    private let push: RemotePushStarting

    init(
        center: NotificationCenterClient = SystemNotificationCenter(),
        defaults: UserDefaults = .standard,
        clock: ZoixClock = SystemZoixClock(),
        push: RemotePushStarting = PushRuntime.controller
    ) {
        self.center = center
        self.scheduler = LocalNotificationScheduler(center: center)
        self.defaults = defaults
        self.clock = clock
        self.push = push
        self.settings = NotificationStorage.loadSettings(from: defaults)
        self.streak = NotificationStorage.loadStreak(from: defaults)
        self.authorization = .notDetermined
        self.streakTracker = StreakTracker(store: UserDefaultsStreakStore(defaults: defaults), clock: clock)
    }

    /// The explainer is the first launch of this feature, including the first launch after an update.
    /// Screenshot runs skip it so the store captures stay on the three tabs.
    var shouldShowExplainer: Bool {
        guard !ScreenshotSample.isEnabled else { return false }
        return !settings.hasSeenExplainer
    }

    var reminderDate: Date {
        var parts = clock.calendar.dateComponents([.year, .month, .day], from: clock.now())
        parts.hour = settings.reminderHour
        parts.minute = settings.reminderMinute
        return clock.calendar.date(from: parts) ?? clock.now()
    }

    var streakSummary: String {
        streak.count == 1 ? "1 day" : "\(streak.count) days"
    }

    /// Records today's open, then rebuilds pending requests.
    /// A day that was just opened does not keep a streak alert for later the same day.
    func handleBecameActive() async {
        guard !ScreenshotSample.isEnabled else { return }
        streak = streakTracker.recordOpen()
        authorization = await center.authorizationStatus()
        if authorization.allowsScheduling {
            await push.notificationsWereAllowed()
        }
        await reschedule()
    }

    func refresh() async {
        guard !ScreenshotSample.isEnabled else { return }
        authorization = await center.authorizationStatus()
        await reschedule()
    }

    func allowFromExplainer() async {
        settings.hasSeenExplainer = true
        persistSettings()
        // Let the explanation screen dismiss before iOS presents its permission prompt.
        await Task.yield()
        await requestAndApplyMaster(turnOnIfGranted: true)
    }

    func declineExplainer() {
        guard !settings.hasSeenExplainer else { return }
        settings.hasSeenExplainer = true
        persistSettings()
    }

    func setMasterEnabled(_ enabled: Bool) async {
        if enabled, authorization == .notDetermined {
            await requestAndApplyMaster(turnOnIfGranted: true)
            return
        }
        settings.masterEnabled = enabled
        persistSettings()
        await reschedule()
    }

    func setDailyReminderEnabled(_ enabled: Bool) async {
        settings.dailyReminderEnabled = enabled
        persistSettings()
        await reschedule()
    }

    func setStreakAlertsEnabled(_ enabled: Bool) async {
        settings.streakAlertsEnabled = enabled
        persistSettings()
        await reschedule()
    }

    func setMotivationalEnabled(_ enabled: Bool) async {
        settings.motivationalEnabled = enabled
        persistSettings()
        await reschedule()
    }

    func setReminderTime(_ date: Date) async {
        let parts = clock.calendar.dateComponents([.hour, .minute], from: date)
        await setReminderTime(hour: parts.hour ?? NotificationSettings.defaultHour, minute: parts.minute ?? NotificationSettings.defaultMinute)
    }

    func setReminderTime(hour: Int, minute: Int) async {
        settings.reminderHour = min(max(hour, 0), 23)
        settings.reminderMinute = min(max(minute, 0), 59)
        persistSettings()
        await reschedule()
    }

    private func requestAndApplyMaster(turnOnIfGranted: Bool) async {
        let granted = (try? await center.requestAuthorization()) ?? false
        authorization = await center.authorizationStatus()
        if turnOnIfGranted {
            settings.masterEnabled = granted
            persistSettings()
        }
        if authorization.allowsScheduling {
            await push.notificationsWereAllowed()
        }
        await reschedule()
    }

    private func persistSettings() {
        NotificationStorage.save(settings, to: defaults)
    }

    private func reschedule() async {
        guard !ScreenshotSample.isEnabled else { return }
        await scheduler.reschedule(
            settings: settings,
            streak: streak,
            now: clock.now(),
            calendar: clock.calendar
        )
    }
}
