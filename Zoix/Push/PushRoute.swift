import Foundation

/// Where a remote message should go after the person taps it.
enum PushRoute: Equatable {
    /// An https page that is not a gift or a checkout. Shown in the in-app browser.
    case inAppSafari(URL)
    /// A gift or checkout link. Safari opens it outside the app, same as Home.
    case external(URL)
    case tab(AppTab)
}

/// Reads the `link` and `tab` keys from a Firebase Cloud Messaging payload.
enum PushRouter {
    /// `link` wins when it is an https URL. Otherwise `tab` must be `home`, `updates`, or `word`.
    static func route(userInfo: [AnyHashable: Any]) -> PushRoute? {
        if let link = string(in: userInfo, key: "link"), let url = httpsURL(link) {
            if ExternalLinkPolicy.decision(for: url) == .openOutsideApp {
                return .external(url)
            }
            return .inAppSafari(url)
        }
        switch string(in: userInfo, key: "tab")?.lowercased() {
        case "home":
            return .tab(.home)
        case "updates":
            return .tab(.updates)
        case "word":
            return .tab(.word)
        default:
            return nil
        }
    }

    private static func httpsURL(_ raw: String) -> URL? {
        guard let url = URL(string: raw), url.scheme?.lowercased() == "https" else { return nil }
        guard let host = url.host, !host.isEmpty else { return nil }
        return url
    }

    private static func string(in userInfo: [AnyHashable: Any], key: String) -> String? {
        if let value = trimmed(userInfo[key]) { return value }
        if let data = userInfo["data"] as? [AnyHashable: Any], let value = trimmed(data[key]) {
            return value
        }
        return nil
    }

    private static func trimmed(_ value: Any?) -> String? {
        guard let text = value as? String else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// A page the root view should present. A new value is a new tap, even when the URL matches the last one.
struct PushOpen: Identifiable {
    let id = UUID()
    let url: URL
}
