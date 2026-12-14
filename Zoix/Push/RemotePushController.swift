import Foundation
import Observation

/// Registers for remote messages after notification permission, subscribes every device to
/// `zoix-all`, and sends the FCM token to the foundation only while a member is signed in.
@MainActor
@Observable
final class RemotePushController: RemotePushStarting {
    static let broadcastTopic = "zoix-all"
    static let platform = "ios"

    private(set) var isConfigured = false
    private(set) var isSignedIn = false
    private(set) var memberEmail: String?
    private(set) var statusMessage: String?
    private(set) var fcmToken: String?

    var safariOpen: PushOpen?
    var externalOpen: PushOpen?
    var requestedTab: AppTab?
    private(set) var tabNonce = 0

    private let configuration: FirebaseConfiguring
    private let registrar: RemoteNotificationRegistering
    private let messaging: MessagingTokenClient
    private let session: MemberSession
    private let api: DeviceTokenRegistering
    private let appVersion: String
    private let bundle: Bundle
    private var didPrepare = false

    init(
        configuration: FirebaseConfiguring,
        registrar: RemoteNotificationRegistering,
        messaging: MessagingTokenClient,
        session: MemberSession,
        api: DeviceTokenRegistering,
        appVersion: String,
        bundle: Bundle = .main
    ) {
        self.configuration = configuration
        self.registrar = registrar
        self.messaging = messaging
        self.session = session
        self.api = api
        self.appVersion = appVersion
        self.bundle = bundle
    }

    /// Safe to call more than once. Does not call `FirebaseApp.configure()` when the plist is missing.
    func prepare() {
        guard !didPrepare else { return }
        didPrepare = true
        isConfigured = configuration.configureIfPresent(in: bundle)
        guard isConfigured else { return }
        isSignedIn = session.isSignedIn
        memberEmail = session.email
        messaging.start { [weak self] token in
            Task { @MainActor in
                await self?.didRefreshFCMToken(token)
            }
        }
    }

    func notificationsWereAllowed() async {
        guard isConfigured else { return }
        registrar.registerForRemoteNotifications()
    }

    func didRegisterAPNsToken(_ deviceToken: Data) {
        guard isConfigured else { return }
        messaging.setAPNsToken(deviceToken)
    }

    func didRefreshFCMToken(_ token: String?) async {
        guard isConfigured, let token, !token.isEmpty else { return }
        fcmToken = token
        try? await messaging.subscribe(toTopic: Self.broadcastTopic)
        await registerCurrentTokenIfSignedIn()
    }

    func signIn() async {
        guard isConfigured else {
            statusMessage = "This build has no Firebase configuration file."
            return
        }
        do {
            try await session.signIn()
        } catch MemberSessionError.cancelled {
            return
        } catch {
            statusMessage = "Sign in with Google did not finish."
            return
        }
        memberEmail = session.email
        isSignedIn = session.isSignedIn
        statusMessage = nil
        await registerCurrentTokenIfSignedIn()
    }

    /// Unregister while Firebase Auth is still signed in. The callable rejects a signed-out caller.
    func signOut() async {
        if isConfigured, session.isSignedIn, let token = fcmToken {
            do {
                try await api.unregisterDeviceToken(token)
            } catch {
                statusMessage = "This device is still registered. Sign out was not finished."
                return
            }
        }
        do {
            try session.signOut()
        } catch {
            statusMessage = "Sign out did not finish."
            return
        }
        memberEmail = nil
        isSignedIn = false
        statusMessage = nil
    }

    func handleTap(userInfo: [AnyHashable: Any]) {
        switch PushRouter.route(userInfo: userInfo) {
        case .inAppSafari(let url):
            safariOpen = PushOpen(url: url)
        case .external(let url):
            externalOpen = PushOpen(url: url)
        case .tab(let tab):
            requestedTab = tab
            tabNonce += 1
        case nil:
            break
        }
    }

    private func registerCurrentTokenIfSignedIn() async {
        guard isConfigured, session.isSignedIn, let token = fcmToken else { return }
        try? await api.registerDeviceToken(token, platform: Self.platform, appVersion: appVersion)
    }
}
