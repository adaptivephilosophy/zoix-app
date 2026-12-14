import Foundation

protocol ZoixClock {
    func now() -> Date
    var calendar: Calendar { get }
}

struct SystemZoixClock: ZoixClock {
    func now() -> Date { Date() }
    var calendar: Calendar { Calendar.current }
}

protocol StreakStoring: AnyObject {
    func load() -> StreakRecord
    func save(_ record: StreakRecord)
}

/// Updates the open-day streak. Same calendar day does not increment. A gap resets to 1.
struct StreakTracker {
    var store: StreakStoring
    var clock: ZoixClock

    func recordOpen() -> StreakRecord {
        let updated = StreakMath.recordOpen(store.load(), at: clock.now(), calendar: clock.calendar)
        store.save(updated)
        return updated
    }
}

enum StreakMath {
    static func recordOpen(_ record: StreakRecord, at now: Date, calendar: Calendar) -> StreakRecord {
        let record = record.sanitized()
        let today = LocalDayKey.string(for: now, calendar: calendar)
        if record.lastOpenDayKey == today {
            return StreakRecord(count: max(record.count, 1), lastOpenDayKey: today)
        }
        let previous = calendar.date(byAdding: .day, value: -1, to: now) ?? now
        let yesterday = LocalDayKey.string(for: previous, calendar: calendar)
        let count = record.lastOpenDayKey == yesterday ? record.count + 1 : 1
        return StreakRecord(count: count, lastOpenDayKey: today)
    }
}

enum NotificationStorage {
    static let settingsKey = "zoix.notification.settings"
    static let streakKey = "zoix.streak.record"

    static func loadSettings(from defaults: UserDefaults) -> NotificationSettings {
        guard let data = defaults.data(forKey: settingsKey),
              let settings = try? JSONDecoder().decode(NotificationSettings.self, from: data) else {
            return .default
        }
        return settings.sanitized()
    }

    static func save(_ settings: NotificationSettings, to defaults: UserDefaults) {
        guard let data = try? JSONEncoder().encode(settings.sanitized()) else { return }
        defaults.set(data, forKey: settingsKey)
    }

    static func loadStreak(from defaults: UserDefaults) -> StreakRecord {
        guard let data = defaults.data(forKey: streakKey),
              let record = try? JSONDecoder().decode(StreakRecord.self, from: data) else {
            return .empty
        }
        return record.sanitized()
    }

    static func save(_ record: StreakRecord, to defaults: UserDefaults) {
        guard let data = try? JSONEncoder().encode(record.sanitized()) else { return }
        defaults.set(data, forKey: streakKey)
    }
}

final class UserDefaultsStreakStore: StreakStoring {
    let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    func load() -> StreakRecord {
        NotificationStorage.loadStreak(from: defaults)
    }

    func save(_ record: StreakRecord) {
        NotificationStorage.save(record, to: defaults)
    }
}
