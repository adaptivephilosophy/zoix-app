import Foundation

/// Turns Firebase on only when the real plist is in the bundle.
@MainActor
protocol FirebaseConfiguring: AnyObject {
    func configureIfPresent(in bundle: Bundle) -> Bool
}

/// `UIApplication.registerForRemoteNotifications`.
@MainActor
protocol RemoteNotificationRegistering: AnyObject {
    func registerForRemoteNotifications()
}

/// Firebase Cloud Messaging, behind a seam so tests do not talk to Firebase.
protocol MessagingTokenClient: AnyObject {
    func start(onToken: @escaping (String?) -> Void)
    func setAPNsToken(_ deviceToken: Data)
    func subscribe(toTopic topic: String) async throws
}

/// Optional Google sign-in. The email comes from Firebase Auth after a successful sign-in.
@MainActor
protocol MemberSession: AnyObject {
    var isSignedIn: Bool { get }
    var email: String? { get }
    func signIn() async throws
    func signOut() throws
}

/// Callable functions `registerDeviceToken` and `unregisterDeviceToken` in `us-central1`.
@MainActor
protocol DeviceTokenRegistering: AnyObject {
    func registerDeviceToken(_ token: String, platform: String, appVersion: String) async throws
    func unregisterDeviceToken(_ token: String) async throws
}

enum MemberSessionError: Error, Equatable {
    case cancelled
    case notConfigured
    case failed
}

/// Called once notification permission allows alerts. Not now does not call this.
@MainActor
protocol RemotePushStarting: AnyObject {
    func notificationsWereAllowed() async
}
