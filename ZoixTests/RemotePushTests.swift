import XCTest
@testable import Zoix

@MainActor
final class RemotePushTests: XCTestCase {
    func testTokenRegistrationRunsOnlyWhileSignedIn() async {
        let messaging = RecordingMessaging()
        let api = RecordingTokenAPI()
        let session = RecordingSession()
        let controller = makeController(messaging: messaging, session: session, api: api)
        await controller.prepare()

        await controller.didRefreshFCMToken("token-a")
        XCTAssertEqual(messaging.topics, [RemotePushController.broadcastTopic])
        XCTAssertTrue(api.registrations.isEmpty)

        session.isSignedIn = true
        session.email = "member@example.com"
        await controller.signIn()
        XCTAssertEqual(api.registrations.map(\.token), ["token-a"])
        XCTAssertEqual(api.registrations.map(\.platform), ["ios"])
        XCTAssertEqual(api.registrations.map(\.appVersion), ["1.0.0"])

        await controller.didRefreshFCMToken("token-b")
        XCTAssertEqual(messaging.topics, [RemotePushController.broadcastTopic, RemotePushController.broadcastTopic])
        XCTAssertEqual(api.registrations.map(\.token), ["token-a", "token-b"])
    }

    func testUnsignedDeviceStillSubscribesToTheBroadcastTopic() async {
        let messaging = RecordingMessaging()
        let api = RecordingTokenAPI()
        let controller = makeController(messaging: messaging, session: RecordingSession(), api: api)
        await controller.prepare()
        await controller.didRefreshFCMToken("token-a")
        await controller.didRefreshFCMToken("")
        XCTAssertEqual(messaging.topics, ["zoix-all"])
        XCTAssertTrue(api.registrations.isEmpty)
        XCTAssertTrue(api.unregistrations.isEmpty)
    }

    func testSignOutUnregistersWhileTheMemberIsStillSignedIn() async {
        let api = RecordingTokenAPI()
        let session = RecordingSession()
        session.isSignedIn = true
        session.email = "member@example.com"
        api.session = session
        let controller = makeController(session: session, api: api)
        await controller.prepare()
        XCTAssertEqual(controller.memberEmail, "member@example.com")
        await controller.didRefreshFCMToken("token-a")

        await controller.signOut()

        XCTAssertEqual(api.unregistrations, ["token-a"])
        XCTAssertEqual(api.signedInAtUnregister, [true])
        XCTAssertFalse(session.isSignedIn)
        XCTAssertFalse(controller.isSignedIn)
        XCTAssertNil(controller.memberEmail)
    }

    func testConfigureIsSkippedWhenThePlistIsAbsent() async throws {
        let missing = try temporaryBundle(includePlist: false)
        XCTAssertFalse(FirebasePlistGate.isPresent(in: missing))
        XCTAssertFalse(FirebaseAppConfiguration().configureIfPresent(in: missing))

        let present = try temporaryBundle(includePlist: true)
        XCTAssertTrue(FirebasePlistGate.isPresent(in: present))

        let configuration = RecordingConfiguration(configured: false)
        let registrar = RecordingRegistrar()
        let messaging = RecordingMessaging()
        let api = RecordingTokenAPI()
        let controller = RemotePushController(
            configuration: configuration,
            registrar: registrar,
            messaging: messaging,
            session: RecordingSession(),
            api: api,
            appVersion: "1.0.0",
            bundle: missing
        )
        await controller.prepare()
        XCTAssertFalse(controller.isConfigured)
        XCTAssertEqual(configuration.attempts, 1)
        await controller.notificationsWereAllowed()
        controller.didRegisterAPNsToken(Data([0x01, 0x02]))
        await controller.didRefreshFCMToken("token-a")
        await controller.signIn()
        XCTAssertEqual(registrar.registerCalls, 0)
        XCTAssertTrue(messaging.apnsTokens.isEmpty)
        XCTAssertTrue(messaging.topics.isEmpty)
        XCTAssertTrue(api.registrations.isEmpty)
        XCTAssertEqual(controller.statusMessage, "This build has no Firebase configuration file.")
    }

    func testTapOpensAnHttpsLinkAndSwitchesTabs() {
        let controller = makeController()
        controller.handleTap(userInfo: ["link": "https://zoix.ai/notes", "tab": "home"])
        XCTAssertEqual(controller.safariOpen?.url.absoluteString, "https://zoix.ai/notes")
        XCTAssertEqual(controller.tabNonce, 0)

        controller.handleTap(userInfo: ["tab": "word"])
        XCTAssertEqual(controller.requestedTab, .word)
        XCTAssertEqual(controller.tabNonce, 1)

        controller.handleTap(userInfo: ["tab": "updates"])
        XCTAssertEqual(controller.requestedTab, .updates)

        controller.handleTap(userInfo: ["tab": "home"])
        XCTAssertEqual(controller.requestedTab, .home)
    }

    func testTapRoutingRejectsNonHttpsAndUnknownTabs() {
        XCTAssertEqual(
            PushRouter.route(userInfo: ["link": "https://zoix.ai/a"]),
            .inAppSafari(URL(string: "https://zoix.ai/a")!)
        )
        XCTAssertEqual(
            PushRouter.route(userInfo: ["data": ["link": "https://zoix.ai/nested"]]),
            .inAppSafari(URL(string: "https://zoix.ai/nested")!)
        )
        XCTAssertNil(PushRouter.route(userInfo: ["link": "http://zoix.ai"]))
        XCTAssertNil(PushRouter.route(userInfo: ["link": "zoix://home"]))
        XCTAssertNil(PushRouter.route(userInfo: ["tab": "settings"]))
        XCTAssertEqual(
            PushRouter.route(userInfo: ["link": "not a url", "tab": "updates"]),
            .tab(.updates)
        )
        XCTAssertEqual(PushRouter.route(userInfo: ["tab": "WORD"]), .tab(.word))

        let giving = URL(string: "https://www.paypal.com/ncp/payment/7LP669JW6TBYW")!
        XCTAssertEqual(PushRouter.route(userInfo: ["link": giving.absoluteString]), .external(giving))
    }

    func testExplainerMentionsMessagesFromTheFoundation() {
        let copy = [
            NotificationCopy.explainerIntro,
            NotificationCopy.explainerFoundationBody,
            NotificationCopy.masterFooter
        ].joined(separator: " ")
        XCTAssertTrue(copy.localizedCaseInsensitiveContains("foundation"))
        XCTAssertTrue(copy.localizedCaseInsensitiveContains("occasional"))
        XCTAssertFalse(copy.localizedCaseInsensitiveContains("no push"))
    }

    private func makeController(
        configured: Bool = true,
        messaging: RecordingMessaging? = nil,
        session: RecordingSession? = nil,
        api: RecordingTokenAPI? = nil
    ) -> RemotePushController {
        RemotePushController(
            configuration: RecordingConfiguration(configured: configured),
            registrar: RecordingRegistrar(),
            messaging: messaging ?? RecordingMessaging(),
            session: session ?? RecordingSession(),
            api: api ?? RecordingTokenAPI(),
            appVersion: "1.0.0"
        )
    }

    private func temporaryBundle(includePlist: Bool) throws -> Bundle {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("zoix-push-\(UUID().uuidString)")
            .appendingPathExtension("bundle")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let info = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0"><dict></dict></plist>
        """
        try Data(info.utf8).write(to: root.appendingPathComponent("Info.plist"))
        if includePlist {
            try Data(info.utf8).write(to: root.appendingPathComponent("GoogleService-Info.plist"))
        }
        addTeardownBlock {
            try? FileManager.default.removeItem(at: root)
        }
        return try XCTUnwrap(Bundle(url: root))
    }
}

@MainActor
private final class RecordingConfiguration: FirebaseConfiguring {
    var configured: Bool
    private(set) var attempts = 0

    init(configured: Bool) {
        self.configured = configured
    }

    func configureIfPresent(in bundle: Bundle) -> Bool {
        attempts += 1
        return configured
    }
}

@MainActor
private final class RecordingRegistrar: RemoteNotificationRegistering {
    private(set) var registerCalls = 0

    func registerForRemoteNotifications() {
        registerCalls += 1
    }
}

private final class RecordingMessaging: MessagingTokenClient {
    private(set) var topics: [String] = []
    private(set) var apnsTokens: [Data] = []

    func start(onToken: @escaping (String?) -> Void) {}

    func setAPNsToken(_ deviceToken: Data) {
        apnsTokens.append(deviceToken)
    }

    func subscribe(toTopic topic: String) async throws {
        topics.append(topic)
    }
}

@MainActor
private final class RecordingSession: MemberSession {
    var isSignedIn = false
    var email: String?
    private(set) var signInCalls = 0

    func signIn() async throws {
        signInCalls += 1
        isSignedIn = true
    }

    func signOut() throws {
        isSignedIn = false
        email = nil
    }
}

@MainActor
private final class RecordingTokenAPI: DeviceTokenRegistering {
    struct Registration: Equatable {
        var token: String
        var platform: String
        var appVersion: String
    }

    var session: RecordingSession?
    private(set) var registrations: [Registration] = []
    private(set) var unregistrations: [String] = []
    private(set) var signedInAtUnregister: [Bool] = []

    func registerDeviceToken(_ token: String, platform: String, appVersion: String) async throws {
        registrations.append(Registration(token: token, platform: platform, appVersion: appVersion))
    }

    func unregisterDeviceToken(_ token: String) async throws {
        signedInAtUnregister.append(session?.isSignedIn ?? false)
        unregistrations.append(token)
    }
}
