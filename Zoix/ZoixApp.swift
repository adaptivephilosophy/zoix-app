import SwiftUI

@main
struct ZoixApp: App {
    @UIApplicationDelegateAdaptor(ZoixAppDelegate.self) private var appDelegate

    init() {
        ZoixColor.applyChrome()
        LocalNotificationBootstrap.configure()
        PushRuntime.prepare()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .onOpenURL { url in
                    if !ReferralRuntime.open(url) {
                        _ = PushRuntime.handleOpenURL(url)
                    }
                }
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                    guard let url = activity.webpageURL else { return }
                    _ = ReferralRuntime.open(url)
                }
        }
    }
}
