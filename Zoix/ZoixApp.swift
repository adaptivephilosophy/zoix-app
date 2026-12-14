import SwiftUI

@main
struct ZoixApp: App {
    init() {
        ZoixColor.applyChrome()
        LocalNotificationBootstrap.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
