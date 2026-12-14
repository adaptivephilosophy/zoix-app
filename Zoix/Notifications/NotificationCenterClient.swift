import Foundation
import UserNotifications

/// Wraps `UNUserNotificationCenter` so scheduling can be tested without the system center.
protocol NotificationCenterClient: AnyObject {
    func authorizationStatus() async -> NotificationAuthorization
    func requestAuthorization() async throws -> Bool
    func add(_ notification: ScheduledLocalNotification) async throws
    func pendingRequests() async -> [ScheduledLocalNotification]
    func removePendingRequests(withIdentifiers identifiers: [String]) async
}

/// Shows a Zoix reminder when the app is open. The center's delegate is weak, so this object is kept for the process lifetime.
final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        guard ZoixNotificationID.isOwned(notification.request.identifier) else {
            completionHandler([])
            return
        }
        completionHandler([.banner, .sound, .list])
    }
}

enum LocalNotificationBootstrap {
    private static let presenter = NotificationPresenter()

    /// Local notifications only. This does not register for remote push.
    static func configure() {
        UNUserNotificationCenter.current().delegate = presenter
    }
}

final class SystemNotificationCenter: NotificationCenterClient {
    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    func authorizationStatus() async -> NotificationAuthorization {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined:
            return .notDetermined
        case .denied:
            return .denied
        case .authorized:
            return .authorized
        case .provisional:
            return .provisional
        case .ephemeral:
            return .ephemeral
        @unknown default:
            return .denied
        }
    }

    func requestAuthorization() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound])
    }

    func add(_ notification: ScheduledLocalNotification) async throws {
        let content = UNMutableNotificationContent()
        content.title = notification.title
        content.body = notification.body
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(
            dateMatching: notification.dateComponents(calendar: .current),
            repeats: notification.repeats
        )
        let request = UNNotificationRequest(
            identifier: notification.identifier,
            content: content,
            trigger: trigger
        )
        try await center.add(request)
    }

    func pendingRequests() async -> [ScheduledLocalNotification] {
        let requests = await center.pendingNotificationRequests()
        return requests.map { request in
            let components = (request.trigger as? UNCalendarNotificationTrigger)?.dateComponents
            return ScheduledLocalNotification(
                identifier: request.identifier,
                title: request.content.title,
                body: request.content.body,
                hour: components?.hour ?? 0,
                minute: components?.minute ?? 0,
                repeats: (request.trigger as? UNCalendarNotificationTrigger)?.repeats ?? false,
                year: components?.year,
                month: components?.month,
                day: components?.day
            )
        }
    }

    func removePendingRequests(withIdentifiers identifiers: [String]) async {
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }
}
