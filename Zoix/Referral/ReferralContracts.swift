import Foundation

/// Callable contract for the Zoix referral functions.
///
/// Deployed from `apsoftwaredev/adaptive-philosophy`, functions codebase `push`,
/// region `us-central1`, same project as `registerDeviceToken`. The iOS app
/// calls these by name. It does not read or write Firestore. The function
/// creates the code once, on the first successful call for that signed-in
/// member, and stores it on the member profile.
///
/// Every call requires a Firebase Auth user. A signed-out call is rejected.
///
/// `getOrCreateReferralCode()` and `getReferralStats()` return:
///
/// ```
/// {
///   "code": "AB12CD",
///   "shareUrl": "https://zoix.ai/r/AB12CD",
///   "stats": {
///     "friendsReferred": 0,
///     "rewardsEarned": 0,
///     "pendingRewards": 0
///   },
///   "offerCode": null
/// }
/// ```
///
/// `code` is 4 to 32 ASCII letters or digits. `shareUrl` is `https://zoix.ai/r/`
/// plus that code. The three stat fields are integers, zero or greater.
/// `offerCode` is optional: a string, null, or omitted. It is an App Store
/// offer code for this member when a subscription reward is ready. Omit it
/// until a subscription product exists. The app does not present Apple's
/// redemption sheet while `ReferralRewardPolicy.current.subscriptionsEnabled`
/// is false.
///
/// `redeemReferral({ "code": "AB12CD" })` attributes the signed-in member to
/// that code. It returns:
///
/// ```
/// {
///   "accepted": true,
///   "alreadyRedeemed": false,
///   "offerCode": null
/// }
/// ```
///
/// `accepted` means this account is now linked to the code.
/// `alreadyRedeemed` means this account had already redeemed a code.
/// Throw `invalid-argument` or `not-found` for an unknown code, a malformed
/// code, or the member's own code. A repeat call for the same account should
/// succeed with `alreadyRedeemed: true` rather than an error.
/// `offerCode` is the referred member's App Store offer code, or null / omitted.
///
/// Codes are compared without case when the app checks that a person is not
/// redeeming their own code. The value sent to `redeemReferral` is the code
/// from the link, unchanged.
struct ReferralRewardPolicy: Equatable, Sendable {
    /// Zoix has no subscription and no in-app purchase. Offer-code redemption
    /// stays off until a subscription product exists in App Store Connect.
    /// The referral counts still load. Turning this on presents Apple's sheet
    /// when a callable returns `offerCode`.
    static let current = ReferralRewardPolicy(subscriptionsEnabled: false)

    var subscriptionsEnabled: Bool
}

struct ReferralStats: Equatable, Sendable {
    var friendsReferred: Int
    var rewardsEarned: Int
    var pendingRewards: Int
}

struct ReferralProfile: Equatable, Sendable {
    var code: String
    var shareURL: URL
    var stats: ReferralStats
    /// App Store offer code from the function. Ignored in the UI until
    /// subscriptions are enabled.
    var offerCode: String?
}

struct ReferralRedemption: Equatable, Sendable {
    var accepted: Bool
    var alreadyRedeemed: Bool
    var offerCode: String?
}

enum ReferralError: Error, Equatable {
    case notSignedIn
    case invalidResponse
    case invalidCode
    case unavailable
}

/// `getOrCreateReferralCode`, `getReferralStats`, and `redeemReferral`.
@MainActor
protocol ReferralAPI: AnyObject {
    func getOrCreateReferralCode() async throws -> ReferralProfile
    func getReferralStats() async throws -> ReferralProfile
    func redeemReferral(code: String) async throws -> ReferralRedemption
}

/// A referral code from a link, kept until it is redeemed or rejected.
@MainActor
protocol ReferralCodeStoring: AnyObject {
    var pendingCode: String? { get set }
}

@MainActor
final class UserDefaultsReferralStore: ReferralCodeStoring {
    static let key = "zoix.referral.pendingCode"

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var pendingCode: String? {
        get {
            guard let stored = defaults.string(forKey: Self.key), ReferralLink.isValidCode(stored) else {
                return nil
            }
            return stored
        }
        set {
            if let newValue, ReferralLink.isValidCode(newValue) {
                defaults.set(newValue, forKey: Self.key)
            } else {
                defaults.removeObject(forKey: Self.key)
            }
        }
    }
}

/// Turns callable JSON into the types above. Firebase is not involved.
enum ReferralPayload {
    static func profile(from data: Any) -> ReferralProfile? {
        guard let json = object(data) else { return nil }
        guard let code = string(json["code"]), ReferralLink.isValidCode(code) else { return nil }
        guard let serverURL = string(json["shareUrl"]),
              let shareURL = ReferralLink.canonicalShareURL(code: code, server: serverURL) else {
            return nil
        }
        guard let statsValue = json["stats"], let statsJSON = object(statsValue), let stats = stats(from: statsJSON) else {
            return nil
        }
        return ReferralProfile(
            code: code,
            shareURL: shareURL,
            stats: stats,
            offerCode: offerCode(json["offerCode"])
        )
    }

    static func redemption(from data: Any) -> ReferralRedemption? {
        guard let json = object(data) else { return nil }
        guard let accepted = bool(json["accepted"]), let alreadyRedeemed = bool(json["alreadyRedeemed"]) else {
            return nil
        }
        return ReferralRedemption(
            accepted: accepted,
            alreadyRedeemed: alreadyRedeemed,
            offerCode: offerCode(json["offerCode"])
        )
    }

    private static func stats(from json: [String: Any]) -> ReferralStats? {
        guard let friends = wholeNumber(json["friendsReferred"]),
              let earned = wholeNumber(json["rewardsEarned"]),
              let pending = wholeNumber(json["pendingRewards"]) else {
            return nil
        }
        return ReferralStats(friendsReferred: friends, rewardsEarned: earned, pendingRewards: pending)
    }

    /// Empty, null, and omitted offer codes are nil. A bad offer code does not
    /// fail the rest of the payload: the counts and the referral code still load.
    private static func offerCode(_ value: Any?) -> String? {
        guard let text = string(value) else { return nil }
        guard (4...64).contains(text.count) else { return nil }
        let allowed = text.allSatisfy { character in
            character.isASCII && (character.isLetter || character.isNumber || character == "-")
        }
        return allowed ? text : nil
    }

    private static func string(_ value: Any?) -> String? {
        guard let text = value as? String else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Swift dictionaries are invariant, so `[String: NSNumber]` does not cast to
    /// `[String: Any]`. Callable JSON also arrives as `NSDictionary`. Both are
    /// the same object the contract describes.
    private static func object(_ value: Any?) -> [String: Any]? {
        if let json = value as? [String: Any] {
            return json
        }
        if let numbers = value as? [String: NSNumber] {
            return numbers.mapValues { $0 }
        }
        guard let raw = value as? NSDictionary else { return nil }
        var json: [String: Any] = [:]
        json.reserveCapacity(raw.count)
        for key in raw.allKeys {
            guard let key = key as? String else { return nil }
            json[key] = raw[key]
        }
        guard json.count == raw.count else { return nil }
        return json
    }

    private static func bool(_ value: Any?) -> Bool? {
        if let number = value as? NSNumber, CFGetTypeID(number) == CFBooleanGetTypeID() {
            return number.boolValue
        }
        if let value = value as? Bool { return value }
        return nil
    }

    /// Firebase sends JSON numbers as `NSNumber`. `0` and `1` also bridge to
    /// `Bool`, so a boolean check has to use the Core Foundation type.
    private static func wholeNumber(_ value: Any?) -> Int? {
        if let number = value as? NSNumber {
            if CFGetTypeID(number) == CFBooleanGetTypeID() { return nil }
            return whole(number.doubleValue)
        }
        if let value = value as? Int {
            return value >= 0 ? value : nil
        }
        if let value = value as? Double {
            return whole(value)
        }
        return nil
    }

    private static func whole(_ value: Double) -> Int? {
        guard value.rounded() == value, value >= 0, value <= Double(Int.max) else { return nil }
        return Int(value)
    }
}

enum ReferralCopy {
    static let screenTitle = "Refer a friend"
    static let settingsFooter = "Share your code. Friends who join with it are counted on your account."
    static let signedOut = "Sign in to see your referral code."
    static let signIn = "Sign in with Google"
    static let signInUnavailable = "Sign in with Google is off in this build."
    static let loading = "Loading your referral code"
    static let loadFailed = "Your referral code could not be loaded."
    static let refreshFailed = "The latest counts could not be loaded."
    static let tryAgain = "Try again"
    static let yourCode = "Your code"
    static let share = "Share"
    static let shareMessage = "Join me on Zoix."
    static let shareSubject = "Zoix"
    static let friendsReferred = "Friends referred"
    static let rewardsEarned = "Rewards earned"
    static let rewardsPending = "Rewards pending"
    static let trackingOnlyFooter = "A subscription reward is not part of this version. The counts above are kept with your account."
    static let subscriptionFooter = "When an offer code is ready, it is redeemed in the App Store sheet."
    static let offerCodeLabel = "Offer code"
    static let offerCodeHint = "Enter this code in the App Store sheet."
    static let redeemOffer = "Redeem offer code"
    static let pendingSaved = "A referral code from your link is saved. Sign in to apply it."
    static let recorded = "Referral recorded."
    static let alreadyRecorded = "This referral was already recorded."
    static let ownCode = "This code is already yours."
    static let rejected = "That referral code could not be used."
    static let redeemLater = "The referral could not be recorded. It will be tried again."

    static let uiStrings = [
        screenTitle,
        settingsFooter,
        signedOut,
        signIn,
        signInUnavailable,
        loading,
        loadFailed,
        refreshFailed,
        tryAgain,
        yourCode,
        share,
        shareMessage,
        shareSubject,
        friendsReferred,
        rewardsEarned,
        rewardsPending,
        trackingOnlyFooter,
        subscriptionFooter,
        offerCodeLabel,
        offerCodeHint,
        redeemOffer,
        pendingSaved,
        recorded,
        alreadyRecorded,
        ownCode,
        rejected,
        redeemLater
    ]
}
