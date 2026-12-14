import XCTest
@testable import Zoix

/// A class so the scheduler and the streak tracker see the same advancing date.
final class ManualClock: ZoixClock {
    var date: Date
    var calendar: Calendar

    init(date: Date, calendar: Calendar) {
        self.date = date
        self.calendar = calendar
    }

    func now() -> Date { date }
}

final class MemoryNotificationCenter: NotificationCenterClient {
    var status: NotificationAuthorization
    var grant = true
    private(set) var authorizationRequests = 0
    private var stored: [String: ScheduledLocalNotification] = [:]

    init(status: NotificationAuthorization) {
        self.status = status
    }

    func authorizationStatus() async -> NotificationAuthorization { status }

    func requestAuthorization() async throws -> Bool {
        authorizationRequests += 1
        if grant {
            status = .authorized
            return true
        }
        status = .denied
        return false
    }

    func add(_ notification: ScheduledLocalNotification) async throws {
        stored[notification.identifier] = notification
    }

    func pendingRequests() async -> [ScheduledLocalNotification] {
        Array(stored.values)
    }

    func removePendingRequests(withIdentifiers identifiers: [String]) async {
        for identifier in identifiers {
            stored.removeValue(forKey: identifier)
        }
    }
}

final class MemoryStreakStore: StreakStoring {
    var record = StreakRecord.empty

    func load() -> StreakRecord { record }

    func save(_ record: StreakRecord) {
        self.record = record
    }
}

final class RecordingPushStart: RemotePushStarting {
    nonisolated(unsafe) var allows = 0

    nonisolated init() {}

    func notificationsWereAllowed() async {
        allows += 1
    }
}

@MainActor
final class NotificationTests: XCTestCase {
    nonisolated(unsafe) private var suiteNames: [String] = []

    nonisolated override func tearDown() {
        for name in suiteNames {
            UserDefaults(suiteName: name)?.removePersistentDomain(forName: name)
        }
        suiteNames.removeAll()
        super.tearDown()
    }

    func testDailyReminderSchedulesAtTheChosenTime() async throws {
        let calendar = utcCalendar()
        let clock = ManualClock(date: date(2026, 5, 2, 10, 0, calendar: calendar), calendar: calendar)
        let center = MemoryNotificationCenter(status: .authorized)
        let controller = try makeController(center: center, clock: clock)
        await controller.handleBecameActive()
        await controller.setMasterEnabled(true)
        await controller.setReminderTime(hour: 19, minute: 45)

        let dailyNote = await notification(center, ZoixNotificationID.dailyReminder)
        let daily = try XCTUnwrap(dailyNote)
        XCTAssertEqual(daily.title, NotificationCopy.dailyTitle)
        XCTAssertEqual(daily.body, NotificationCopy.dailyBody)
        XCTAssertEqual(daily.hour, 19)
        XCTAssertEqual(daily.minute, 45)
        XCTAssertTrue(daily.repeats)
        XCTAssertNil(daily.year)
        XCTAssertNil(daily.month)
        XCTAssertNil(daily.day)
        let components = daily.dateComponents(calendar: calendar)
        XCTAssertEqual(components.hour, 19)
        XCTAssertEqual(components.minute, 45)
        XCTAssertNil(components.year)
        let dailyMatches = await matching(center, ZoixNotificationID.dailyReminder)
        XCTAssertEqual(dailyMatches.count, 1)

        let streakNote = await notification(center, ZoixNotificationID.streakAlert)
        let streak = try XCTUnwrap(streakNote)
        XCTAssertEqual(streak.hour, 19)
        XCTAssertEqual(streak.minute, 45)
        XCTAssertFalse(streak.repeats)
    }

    func testStreakIncrementsAndResetsAcrossDays() {
        let calendar = utcCalendar()
        let clock = ManualClock(date: date(2026, 5, 1, 9, 0, calendar: calendar), calendar: calendar)
        let tracker = StreakTracker(store: MemoryStreakStore(), clock: clock)

        XCTAssertEqual(tracker.recordOpen().count, 1)
        XCTAssertEqual(tracker.recordOpen().count, 1)
        XCTAssertEqual(tracker.recordOpen().lastOpenDayKey, "2026-05-01")

        clock.date = date(2026, 5, 2, 9, 0, calendar: calendar)
        XCTAssertEqual(tracker.recordOpen().count, 2)

        clock.date = date(2026, 5, 3, 23, 30, calendar: calendar)
        XCTAssertEqual(tracker.recordOpen().count, 3)

        clock.date = date(2026, 5, 5, 8, 0, calendar: calendar)
        let reset = tracker.recordOpen()
        XCTAssertEqual(reset.count, 1)
        XCTAssertEqual(reset.lastOpenDayKey, "2026-05-05")

        clock.date = date(2026, 12, 31, 12, 0, calendar: calendar)
        XCTAssertEqual(tracker.recordOpen().count, 1)
        clock.date = date(2027, 1, 1, 12, 0, calendar: calendar)
        let nextYear = tracker.recordOpen()
        XCTAssertEqual(nextYear.count, 2)
        XCTAssertEqual(nextYear.lastOpenDayKey, "2027-01-01")
    }

    func testNoStreakAlertOnADayAlreadyOpened() async throws {
        let calendar = utcCalendar()
        let clock = ManualClock(date: date(2026, 5, 2, 10, 0, calendar: calendar), calendar: calendar)
        let center = MemoryNotificationCenter(status: .authorized)
        let controller = try makeController(center: center, clock: clock)
        await controller.handleBecameActive()
        await controller.setMasterEnabled(true)

        let noteRequest = await notification(center, ZoixNotificationID.streakAlert)
        let note = try XCTUnwrap(noteRequest)
        XCTAssertEqual(note.title, "Don't break your streak")
        XCTAssertEqual(note.year, 2026)
        XCTAssertEqual(note.month, 5)
        XCTAssertEqual(note.day, 3)
        XCTAssertNotEqual(note.day, 2)
        XCTAssertEqual(note.hour, 18)
        XCTAssertEqual(note.minute, 0)
        XCTAssertFalse(note.repeats)
        XCTAssertTrue(note.body.contains("1 day"))
        XCTAssertEqual(controller.streakSummary, "1 day")

        await controller.handleBecameActive()
        let againRequest = await notification(center, ZoixNotificationID.streakAlert)
        let again = try XCTUnwrap(againRequest)
        XCTAssertEqual(again.day, 3)
        let streakMatches = await matching(center, ZoixNotificationID.streakAlert)
        XCTAssertEqual(streakMatches.count, 1)
        XCTAssertEqual(controller.streak.count, 1)
    }

    func testStreakAlertIsForTodayOnlyWhenThatDayIsStillUnopened() async throws {
        let calendar = utcCalendar()
        let center = MemoryNotificationCenter(status: .authorized)
        let scheduler = LocalNotificationScheduler(center: center)
        var settings = NotificationSettings.default
        settings.masterEnabled = true
        let streak = StreakRecord(count: 4, lastOpenDayKey: "2026-05-01")

        let morning = date(2026, 5, 2, 10, 0, calendar: calendar)
        await scheduler.reschedule(settings: settings, streak: streak, now: morning, calendar: calendar)
        let todayRequest = await notification(center, ZoixNotificationID.streakAlert)
        let today = try XCTUnwrap(todayRequest)
        XCTAssertEqual(today.day, 2)
        XCTAssertEqual(today.month, 5)
        XCTAssertTrue(today.body.contains("4 days"))

        let evening = date(2026, 5, 2, 19, 0, calendar: calendar)
        await scheduler.reschedule(settings: settings, streak: streak, now: evening, calendar: calendar)
        let eveningAlert = await notification(center, ZoixNotificationID.streakAlert)
        XCTAssertNil(eveningAlert)
    }

    func testStreakAlertRollsOverTheMonthAndTheYear() async throws {
        let calendar = utcCalendar()
        let may = ManualClock(date: date(2026, 5, 31, 15, 0, calendar: calendar), calendar: calendar)
        let mayCenter = MemoryNotificationCenter(status: .authorized)
        let mayController = try makeController(center: mayCenter, clock: may)
        await mayController.handleBecameActive()
        await mayController.setMasterEnabled(true)
        let juneRequest = await notification(mayCenter, ZoixNotificationID.streakAlert)
        let june = try XCTUnwrap(juneRequest)
        XCTAssertEqual(june.year, 2026)
        XCTAssertEqual(june.month, 6)
        XCTAssertEqual(june.day, 1)
        XCTAssertNotEqual(june.month, 5)

        let december = ManualClock(date: date(2026, 12, 31, 11, 0, calendar: calendar), calendar: calendar)
        let yearCenter = MemoryNotificationCenter(status: .authorized)
        let yearController = try makeController(center: yearCenter, clock: december)
        await yearController.handleBecameActive()
        await yearController.setMasterEnabled(true)
        let newYearRequest = await notification(yearCenter, ZoixNotificationID.streakAlert)
        let newYear = try XCTUnwrap(newYearRequest)
        XCTAssertEqual(newYear.year, 2027)
        XCTAssertEqual(newYear.month, 1)
        XCTAssertEqual(newYear.day, 1)
    }

    func testTurningAToggleOffRemovesItsPendingRequests() async throws {
        let calendar = utcCalendar()
        let clock = ManualClock(date: date(2026, 5, 2, 10, 0, calendar: calendar), calendar: calendar)
        let center = MemoryNotificationCenter(status: .authorized)
        let controller = try makeController(center: center, clock: clock)
        await controller.handleBecameActive()
        await controller.setMasterEnabled(true)
        await controller.setMotivationalEnabled(true)
        XCTAssertEqual(center.authorizationRequests, 0)
        let scheduled = await ids(center)
        XCTAssertTrue(scheduled.contains(ZoixNotificationID.dailyReminder))
        XCTAssertTrue(scheduled.contains(ZoixNotificationID.streakAlert))
        let encouragement = await motivationalNotes(center)
        XCTAssertEqual(encouragement.count, 7)

        await controller.setDailyReminderEnabled(false)
        let withoutDaily = await ids(center)
        XCTAssertFalse(withoutDaily.contains(ZoixNotificationID.dailyReminder))
        XCTAssertTrue(withoutDaily.contains(ZoixNotificationID.streakAlert))
        let stillEncouraging = await motivationalNotes(center)
        XCTAssertEqual(stillEncouraging.count, 7)

        await controller.setStreakAlertsEnabled(false)
        let withoutStreak = await ids(center)
        XCTAssertFalse(withoutStreak.contains(ZoixNotificationID.streakAlert))
        let onlyEncouragement = Set((await motivationalNotes(center)).map(\.identifier))
        XCTAssertEqual(withoutStreak, onlyEncouragement)
        XCTAssertEqual(onlyEncouragement.count, 7)

        await controller.setMotivationalEnabled(false)
        let clearedNotes = await motivationalNotes(center)
        let cleared = await ids(center)
        XCTAssertTrue(clearedNotes.isEmpty)
        XCTAssertTrue(cleared.isEmpty)

        await controller.setDailyReminderEnabled(true)
        await controller.setStreakAlertsEnabled(true)
        await controller.setMotivationalEnabled(true)
        let restored = await ids(center)
        let restoredNotes = await motivationalNotes(center)
        XCTAssertTrue(restored.contains(ZoixNotificationID.dailyReminder))
        XCTAssertTrue(restored.contains(ZoixNotificationID.streakAlert))
        XCTAssertEqual(restoredNotes.count, 7)

        await controller.setMasterEnabled(false)
        let afterMaster = await ids(center)
        XCTAssertTrue(afterMaster.isEmpty)
        let settings = controller.settings
        XCTAssertTrue(settings.dailyReminderEnabled)
        XCTAssertTrue(settings.streakAlertsEnabled)
        XCTAssertTrue(settings.motivationalEnabled)
        XCTAssertFalse(settings.masterEnabled)
    }

    func testMotivationalNotificationsAreOffByDefault() async throws {
        XCTAssertFalse(NotificationSettings.default.motivationalEnabled)
        XCTAssertEqual(NotificationSettings.default.reminderHour, NotificationSettings.defaultHour)
        XCTAssertEqual(NotificationSettings.defaultHour, 18)
        XCTAssertEqual(NotificationSettings.default.reminderMinute, 0)
        XCTAssertTrue(NotificationSettings.default.dailyReminderEnabled)
        XCTAssertTrue(NotificationSettings.default.streakAlertsEnabled)
        XCTAssertFalse(NotificationSettings.default.masterEnabled)

        let calendar = utcCalendar()
        let clock = ManualClock(date: date(2026, 5, 2, 10, 0, calendar: calendar), calendar: calendar)
        let center = MemoryNotificationCenter(status: .authorized)
        let controller = try makeController(center: center, clock: clock)
        await controller.handleBecameActive()
        await controller.setMasterEnabled(true)

        XCTAssertFalse(controller.settings.motivationalEnabled)
        let offNotes = await motivationalNotes(center)
        XCTAssertTrue(offNotes.isEmpty)
        let dailyRequest = await notification(center, ZoixNotificationID.dailyReminder)
        let daily = try XCTUnwrap(dailyRequest)
        XCTAssertEqual(daily.hour, 18)
        XCTAssertEqual(daily.minute, 0)
        XCTAssertTrue(daily.repeats)
    }

    func testAtMostOneMotivationalNotificationAndTheLineRotates() async throws {
        let calendar = utcCalendar()
        let clock = ManualClock(date: date(2026, 5, 2, 10, 0, calendar: calendar), calendar: calendar)
        let center = MemoryNotificationCenter(status: .authorized)
        let controller = try makeController(center: center, clock: clock)
        await controller.handleBecameActive()
        await controller.setMasterEnabled(true)
        await controller.setDailyReminderEnabled(false)
        await controller.setStreakAlertsEnabled(false)
        await controller.setMotivationalEnabled(true)

        let notes = await motivationalNotes(center)
        XCTAssertEqual(notes.count, 7)
        XCTAssertTrue(notes.allSatisfy { $0.repeats == false })
        let days = Set(notes.compactMap { note in note.day.map { "\(note.year ?? 0)-\(note.month ?? 0)-\($0)" } })
        XCTAssertEqual(days.count, notes.count)
        let first = try XCTUnwrap(notes.min { ($0.day ?? 0) < ($1.day ?? 0) })
        XCTAssertEqual(first.day, 2)
        XCTAssertEqual(first.body, NotificationCopy.motivationalLine(for: clock.date, calendar: calendar))
        let second = try XCTUnwrap(notes.first { $0.day == 3 })
        XCTAssertNotEqual(second.body, first.body)

        clock.date = date(2026, 5, 3, 10, 0, calendar: calendar)
        await controller.refresh()
        let rotated = await motivationalNotes(center)
        XCTAssertEqual(rotated.count, 7)
        XCTAssertFalse(rotated.contains { $0.day == 2 && $0.month == 5 })
        XCTAssertEqual(Set(rotated.compactMap(\.day)).count, rotated.count)
        let may3 = try XCTUnwrap(rotated.first { $0.day == 3 })
        XCTAssertEqual(may3.body, NotificationCopy.motivationalLine(for: clock.date, calendar: calendar))
    }

    func testExplainerDoesNotRequestAuthorizationUntilAccepted() async throws {
        let calendar = utcCalendar()
        let clock = ManualClock(date: date(2026, 4, 1, 12, 0, calendar: calendar), calendar: calendar)
        let center = MemoryNotificationCenter(status: .notDetermined)
        let controller = try makeController(center: center, clock: clock)
        XCTAssertTrue(controller.shouldShowExplainer)
        await controller.handleBecameActive()
        XCTAssertEqual(center.authorizationRequests, 0)
        let beforeChoice = await ids(center)
        XCTAssertTrue(beforeChoice.isEmpty)

        await controller.declineExplainer()
        XCTAssertFalse(controller.shouldShowExplainer)
        XCTAssertEqual(center.authorizationRequests, 0)
        XCTAssertFalse(controller.settings.masterEnabled)
        let afterDecline = await ids(center)
        XCTAssertTrue(afterDecline.isEmpty)
    }

    func testAllowingNotificationsRequestsAuthorizationOnce() async throws {
        let calendar = utcCalendar()
        let clock = ManualClock(date: date(2026, 4, 1, 12, 0, calendar: calendar), calendar: calendar)
        let center = MemoryNotificationCenter(status: .notDetermined)
        let controller = try makeController(center: center, clock: clock)
        await controller.handleBecameActive()
        await controller.allowFromExplainer()

        XCTAssertEqual(center.authorizationRequests, 1)
        XCTAssertFalse(controller.shouldShowExplainer)
        XCTAssertTrue(controller.settings.masterEnabled)
        XCTAssertFalse(controller.settings.motivationalEnabled)
        let dailyRequest = await notification(center, ZoixNotificationID.dailyReminder)
        XCTAssertNotNil(dailyRequest)
        let notes = await motivationalNotes(center)
        XCTAssertTrue(notes.isEmpty)
    }

    func testDeniedPermissionSchedulesNothing() async throws {
        let calendar = utcCalendar()
        let clock = ManualClock(date: date(2026, 4, 1, 12, 0, calendar: calendar), calendar: calendar)
        let center = MemoryNotificationCenter(status: .notDetermined)
        center.grant = false
        let controller = try makeController(center: center, clock: clock)
        await controller.handleBecameActive()
        await controller.allowFromExplainer()

        XCTAssertEqual(center.authorizationRequests, 1)
        XCTAssertFalse(controller.settings.masterEnabled)
        XCTAssertEqual(controller.authorization, .denied)
        let deniedIDs = await ids(center)
        XCTAssertTrue(deniedIDs.isEmpty)

        center.grant = true
        center.status = .authorized
        await controller.setMasterEnabled(true)
        XCTAssertEqual(center.authorizationRequests, 1)
        let allowedIDs = await ids(center)
        XCTAssertFalse(allowedIDs.isEmpty)

        center.status = .denied
        await controller.refresh()
        XCTAssertEqual(controller.authorization, .denied)
        let stillDenied = await ids(center)
        XCTAssertTrue(stillDenied.isEmpty)
    }

    func testDailyReminderCopyDescribesReadingTheWordAndUpdates() {
        XCTAssertEqual(NotificationCopy.dailyTitle, "Daily writing reminder")
        XCTAssertTrue(NotificationCopy.dailyBody.contains("Mot du jour"))
        XCTAssertTrue(NotificationCopy.dailyBody.contains("Updates"))
        XCTAssertFalse(NotificationCopy.dailyBody.localizedCaseInsensitiveContains("start writing"))
        XCTAssertFalse(NotificationCopy.dailyBody.localizedCaseInsensitiveContains("your writing"))
        XCTAssertTrue(NotificationCopy.dailyFooter.localizedCaseInsensitiveContains("no writing editor"))
        XCTAssertTrue(NotificationCopy.explainerDailyBody.localizedCaseInsensitiveContains("does not include a writing editor"))
        XCTAssertEqual(NotificationCopy.streakTitle, "Don't break your streak")
    }

    func testMotivationalLinesAreGentleAndNotClinical() {
        XCTAssertGreaterThanOrEqual(NotificationCopy.motivationalLines.count, 2)
        let banned = ["anxiety", "depression", "therapy", "diagnosis", "symptom", "healing", "clinical", "disorder"]
        for line in NotificationCopy.motivationalLines {
            XCTAssertFalse(line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            for word in banned {
                XCTAssertFalse(line.localizedCaseInsensitiveContains(word), line)
            }
        }
    }

    func testSettingsRoundTripKeepsMotivationalOffAndClampsTheTime() throws {
        let defaults = try makeDefaults()
        XCTAssertEqual(NotificationStorage.loadSettings(from: defaults), .default)
        XCTAssertFalse(NotificationStorage.loadSettings(from: defaults).motivationalEnabled)

        var settings = NotificationSettings.default
        settings.masterEnabled = true
        settings.reminderHour = 21
        settings.reminderMinute = 5
        NotificationStorage.save(settings, to: defaults)
        XCTAssertEqual(NotificationStorage.loadSettings(from: defaults), settings)

        settings.reminderHour = 30
        settings.reminderMinute = -2
        NotificationStorage.save(settings, to: defaults)
        let clamped = NotificationStorage.loadSettings(from: defaults)
        XCTAssertEqual(clamped.reminderHour, 23)
        XCTAssertEqual(clamped.reminderMinute, 0)
        XCTAssertFalse(clamped.motivationalEnabled)
    }

    private func makeController(
        center: MemoryNotificationCenter,
        clock: ManualClock,
        push: RecordingPushStart? = nil
    ) throws -> NotificationController {
        NotificationController(center: center, defaults: try makeDefaults(), clock: clock, push: push ?? RecordingPushStart())
    }

    func testRemoteRegistrationStartsOnlyAfterPermission() async throws {
        let calendar = utcCalendar()
        let clock = ManualClock(date: date(2026, 4, 1, 12, 0, calendar: calendar), calendar: calendar)
        let center = MemoryNotificationCenter(status: .notDetermined)
        let push = RecordingPushStart()
        let controller = try makeController(center: center, clock: clock, push: push)
        await controller.handleBecameActive()
        await controller.declineExplainer()
        XCTAssertEqual(push.allows, 0)

        await controller.allowFromExplainer()
        XCTAssertEqual(push.allows, 1)

        let denied = MemoryNotificationCenter(status: .notDetermined)
        denied.grant = false
        let deniedPush = RecordingPushStart()
        let deniedController = try makeController(center: denied, clock: clock, push: deniedPush)
        await deniedController.allowFromExplainer()
        XCTAssertEqual(deniedPush.allows, 0)
    }

    private func makeDefaults() throws -> UserDefaults {
        let name = "zoix-notifications-\(UUID().uuidString)"
        suiteNames.append(name)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func utcCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    private func date(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        _ hour: Int,
        _ minute: Int,
        calendar: Calendar
    ) -> Date {
        var parts = DateComponents()
        parts.calendar = calendar
        parts.timeZone = calendar.timeZone
        parts.year = year
        parts.month = month
        parts.day = day
        parts.hour = hour
        parts.minute = minute
        parts.second = 0
        return calendar.date(from: parts)!
    }

    private func ids(_ center: MemoryNotificationCenter) async -> Set<String> {
        Set(await center.pendingRequests().map(\.identifier))
    }

    private func motivationalNotes(_ center: MemoryNotificationCenter) async -> [ScheduledLocalNotification] {
        await center.pendingRequests().filter { $0.identifier.hasPrefix(ZoixNotificationID.motivational) }
    }

    private func notification(_ center: MemoryNotificationCenter, _ identifier: String) async -> ScheduledLocalNotification? {
        await center.pendingRequests().first { $0.identifier == identifier }
    }

    private func matching(_ center: MemoryNotificationCenter, _ identifier: String) async -> [ScheduledLocalNotification] {
        await center.pendingRequests().filter { $0.identifier == identifier }
    }
}
