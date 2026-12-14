import Foundation
import UIKit
import FirebaseAuth
import FirebaseCore
import FirebaseFunctions
import FirebaseMessaging
import GoogleSignIn

/// Calls `FirebaseApp.configure()` only when `GoogleService-Info.plist` is in the bundle.
@MainActor
final class FirebaseAppConfiguration: FirebaseConfiguring {
    func configureIfPresent(in bundle: Bundle) -> Bool {
        guard FirebasePlistGate.isPresent(in: bundle) else { return false }
        if FirebaseApp.app() != nil { return true }
        guard let path = bundle.path(forResource: "GoogleService-Info", ofType: "plist"),
              let options = FirebaseOptions(contentsOfFile: path) else {
            return false
        }
        FirebaseApp.configure(options: options)
        return true
    }
}

@MainActor
final class SystemRemoteNotificationRegistrar: RemoteNotificationRegistering {
    func registerForRemoteNotifications() {
        UIApplication.shared.registerForRemoteNotifications()
    }
}

/// Passes the APNs token through, keeps the FCM token, and subscribes to a topic.
final class FirebaseMessagingClient: NSObject, MessagingDelegate, MessagingTokenClient {
    private var onToken: ((String?) -> Void)?

    func start(onToken: @escaping (String?) -> Void) {
        self.onToken = onToken
        Messaging.messaging().delegate = self
        Messaging.messaging().token { token, _ in
            onToken(token)
        }
    }

    func setAPNsToken(_ deviceToken: Data) {
        Messaging.messaging().setAPNSToken(deviceToken, type: .unknown)
        Auth.auth().setAPNSToken(deviceToken, type: .unknown)
    }

    func subscribe(toTopic topic: String) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            Messaging.messaging().subscribe(toTopic: topic) { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }

    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        onToken?(fcmToken)
    }
}

@MainActor
final class FirebaseMemberSession: MemberSession {
    var isSignedIn: Bool {
        Auth.auth().currentUser != nil
    }

    var email: String? {
        Auth.auth().currentUser?.email
    }

    func signIn() async throws {
        guard let clientID = FirebaseApp.app()?.options.clientID, !clientID.isEmpty else {
            throw MemberSessionError.notConfigured
        }
        guard let presenter = ViewPresenter.topMost() else {
            throw MemberSessionError.failed
        }
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        let result: GIDSignInResult
        do {
            result = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenter)
        } catch {
            let nsError = error as NSError
            if nsError.domain == kGIDSignInErrorDomain && nsError.code == GIDSignInError.Code.canceled.rawValue {
                throw MemberSessionError.cancelled
            }
            throw MemberSessionError.failed
        }
        guard let idToken = result.user.idToken?.tokenString else {
            throw MemberSessionError.failed
        }
        let credential = GoogleAuthProvider.credential(
            withIDToken: idToken,
            accessToken: result.user.accessToken.tokenString
        )
        do {
            _ = try await Auth.auth().signIn(with: credential)
        } catch {
            throw MemberSessionError.failed
        }
    }

    func signOut() throws {
        GIDSignIn.sharedInstance.signOut()
        try Auth.auth().signOut()
    }
}

@MainActor
final class FirebaseDeviceTokenAPI: DeviceTokenRegistering {
    private let region = "us-central1"

    func registerDeviceToken(_ token: String, platform: String, appVersion: String) async throws {
        try await call("registerDeviceToken", [
            "token": token,
            "platform": platform,
            "appVersion": appVersion
        ])
    }

    func unregisterDeviceToken(_ token: String) async throws {
        try await call("unregisterDeviceToken", ["token": token])
    }

    private func call(_ name: String, _ data: [String: String]) async throws {
        guard Auth.auth().currentUser != nil else { throw MemberSessionError.notConfigured }
        _ = try await Functions.functions(region: region).httpsCallable(name).call(data)
    }
}

enum ViewPresenter {
    @MainActor
    static func topMost() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? scenes.flatMap(\.windows).first
        var controller = window?.rootViewController
        while let presented = controller?.presentedViewController {
            controller = presented
        }
        return controller
    }
}

enum AppVersion {
    static var short: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        return (version?.isEmpty == false) ? version! : "1.0.0"
    }
}

@MainActor
enum PushRuntime {
    static let controller = RemotePushController(
        configuration: FirebaseAppConfiguration(),
        registrar: SystemRemoteNotificationRegistrar(),
        messaging: FirebaseMessagingClient(),
        session: FirebaseMemberSession(),
        api: FirebaseDeviceTokenAPI(),
        appVersion: AppVersion.short
    )

    static func prepare() {
        controller.prepare()
        NotificationPresenter.remoteTapHandler = { userInfo in
            Task { @MainActor in
                PushRuntime.controller.handleTap(userInfo: userInfo)
            }
        }
    }

    static func handleOpenURL(_ url: URL) -> Bool {
        guard controller.isConfigured else { return false }
        return GIDSignIn.sharedInstance.handle(url)
    }
}
