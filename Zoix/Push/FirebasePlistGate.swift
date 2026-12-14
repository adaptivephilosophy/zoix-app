import Foundation

/// `GoogleService-Info.plist` is downloaded by the foundation and is not in git.
enum FirebasePlistGate {
    static func isPresent(in bundle: Bundle) -> Bool {
        bundle.url(forResource: "GoogleService-Info", withExtension: "plist") != nil
    }
}
