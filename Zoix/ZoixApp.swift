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
                    _ = PushRuntime.handleOpenURL(url)
                }
        }
    }
}
