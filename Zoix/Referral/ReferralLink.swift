import Foundation

/// `https://zoix.ai/r/CODE` links. The code is created by the Cloud Function
/// `getOrCreateReferralCode`, not by the app.
enum ReferralLink {
    static let host = "zoix.ai"
    /// Codes the app will share and redeem. The function must use this alphabet.
    static let minimumCodeLength = 4
    static let maximumCodeLength = 32

    /// The code in a zoix.ai referral link, or nil when the URL is not one.
    /// `https` only. Host `zoix.ai` or `www.zoix.ai`. Path `/r/CODE`, with an
    /// optional trailing slash. Query and fragment are ignored. The code keeps
    /// the case from the path.
    static func code(in url: URL) -> String? {
        guard url.scheme?.lowercased() == "https" else { return nil }
        let host = url.host?.lowercased() ?? ""
        guard host == Self.host || host == "www.\(Self.host)" else { return nil }
        let parts = url.path.split(separator: "/").map(String.init)
        guard parts.count == 2, parts[0].caseInsensitiveCompare("r") == .orderedSame else { return nil }
        let code = parts[1]
        guard isValidCode(code) else { return nil }
        return code
    }

    static func isValidCode(_ code: String) -> Bool {
        guard (minimumCodeLength...maximumCodeLength).contains(code.count) else { return false }
        return code.allSatisfy { character in
            character.isASCII && (character.isLetter || character.isNumber)
        }
    }

    /// Canonical share link. Nil when `code` is not a referral code.
    static func shareURL(for code: String) -> URL? {
        guard isValidCode(code) else { return nil }
        return URL(string: "https://\(host)/r/\(code)")
    }

    /// The link the app shares. The server `shareUrl` must be the same code.
    /// The returned URL is always `https://zoix.ai/r/CODE`.
    static func canonicalShareURL(code: String, server: String) -> URL? {
        guard let canonical = shareURL(for: code) else { return nil }
        guard let serverURL = URL(string: server), self.code(in: serverURL) == code else { return nil }
        return canonical
    }
}
