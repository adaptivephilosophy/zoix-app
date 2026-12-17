import XCTest
@testable import Zoix

final class ReferralLinkTests: XCTestCase {
    func testParsesAReferralLink() {
        let url = URL(string: "https://zoix.ai/r/AB12CD")!
        XCTAssertEqual(ReferralLink.code(in: url), "AB12CD")
        XCTAssertEqual(ReferralLink.shareURL(for: "AB12CD"), url)
    }

    func testParsesWWWTrailingSlashQueryAndFragment() {
        XCTAssertEqual(
            ReferralLink.code(in: URL(string: "https://www.zoix.ai/r/Ab12/")!),
            "Ab12"
        )
        XCTAssertEqual(
            ReferralLink.code(in: URL(string: "https://zoix.ai/r/ZZ99?src=share")!),
            "ZZ99"
        )
        XCTAssertEqual(
            ReferralLink.code(in: URL(string: "https://ZOIX.ai/R/mN8k#top")!),
            "mN8k"
        )
    }

    func testRejectsLinksThatAreNotReferralCodes() {
        let rejected = [
            "http://zoix.ai/r/AB12CD",
            "https://zoix.ai/r/",
            "https://zoix.ai/r/AB",
            "https://zoix.ai/r/AB12CD/extra",
            "https://zoix.ai/connect",
            "https://example.com/r/AB12CD",
            "https://zoix.ai/r/AB12-CD",
            "https://zoix.ai/r/AB12%20CD",
            "https://notzoix.ai/r/AB12CD",
            "zoix://r/AB12CD"
        ]
        for raw in rejected {
            XCTAssertNil(ReferralLink.code(in: URL(string: raw)!), raw)
        }
        XCTAssertNil(ReferralLink.shareURL(for: "no"))
        XCTAssertNil(ReferralLink.shareURL(for: "bad code"))
    }

    func testShareURLRequiresTheServerLinkToNameTheSameCode() {
        let code = "AB12CD"
        XCTAssertEqual(
            ReferralLink.canonicalShareURL(code: code, server: "https://www.zoix.ai/r/AB12CD?x=1")?.absoluteString,
            "https://zoix.ai/r/AB12CD"
        )
        XCTAssertNil(ReferralLink.canonicalShareURL(code: code, server: "https://zoix.ai/r/OTHER1"))
        XCTAssertNil(ReferralLink.canonicalShareURL(code: code, server: "not a url"))
    }
}

@MainActor
final class ReferralModelTests: XCTestCase {
    func testSignedOutLoadDoesNotCallTheFunctions() async {
        let api = FakeReferralAPI()
        let model = makeModel(api: api)
        await model.load(isSignedIn: false)
        XCTAssertEqual(model.phase, .signedOut)
        XCTAssertEqual(api.createCalls, 0)
        XCTAssertEqual(api.statsCalls, 0)
        XCTAssertTrue(api.redeemed.isEmpty)
    }

    func testFirstSignInCreatesTheCodeAndARefreshReadsStats() async {
        let api = FakeReferralAPI()
        api.profile = sampleProfile(friends: 2, earned: 1, pending: 3)
        let model = makeModel(api: api)

        await model.load(isSignedIn: true)
        guard case .ready(let profile) = model.phase else {
            return XCTFail("Expected a loaded profile")
        }
        XCTAssertEqual(profile.code, "AB12CD")
        XCTAssertEqual(profile.shareURL.absoluteString, "https://zoix.ai/r/AB12CD")
        XCTAssertEqual(profile.stats.friendsReferred, 2)
        XCTAssertEqual(profile.stats.rewardsEarned, 1)
        XCTAssertEqual(profile.stats.pendingRewards, 3)
        XCTAssertEqual(api.createCalls, 1)
        XCTAssertEqual(api.statsCalls, 0)

        api.profile = sampleProfile(friends: 4, earned: 1, pending: 0)
        await model.load(isSignedIn: true)
        guard case .ready(let refreshed) = model.phase else {
            return XCTFail("Expected a refreshed profile")
        }
        XCTAssertEqual(refreshed.stats.friendsReferred, 4)
        XCTAssertEqual(api.createCalls, 1)
        XCTAssertEqual(api.statsCalls, 1)
    }

    func testLoadFailureCanBeRetried() async {
        let api = FakeReferralAPI()
        api.createError = ReferralError.unavailable
        let model = makeModel(api: api)
        await model.load(isSignedIn: true)
        XCTAssertEqual(model.phase, .failed(ReferralCopy.loadFailed))

        api.createError = nil
        await model.load(isSignedIn: true)
        guard case .ready = model.phase else {
            return XCTFail("Expected the retry to load")
        }
        XCTAssertEqual(api.createCalls, 2)
    }

    func testRefreshFailureKeepsTheCode() async {
        let api = FakeReferralAPI()
        let model = makeModel(api: api)
        await model.load(isSignedIn: true)
        api.statsError = ReferralError.unavailable
        await model.load(isSignedIn: true)
        guard case .ready(let profile) = model.phase else {
            return XCTFail("Expected the previous profile to stay")
        }
        XCTAssertEqual(profile.code, "AB12CD")
        XCTAssertEqual(model.statusMessage, ReferralCopy.refreshFailed)
    }

    func testIncomingLinkIsStashedUntilSignInThenRedeemed() async {
        let api = FakeReferralAPI()
        let store = MemoryReferralStore()
        let model = makeModel(api: api, store: store)
        let url = URL(string: "https://zoix.ai/r/FRIEND1")!

        let consumed = await model.receive(url, isSignedIn: false)
        XCTAssertTrue(consumed)
        XCTAssertEqual(store.pendingCode, "FRIEND1")
        XCTAssertEqual(model.statusMessage, ReferralCopy.pendingSaved)
        XCTAssertTrue(api.redeemed.isEmpty)
        let ignored = await model.receive(URL(string: "https://zoix.ai/notes")!, isSignedIn: false)
        XCTAssertFalse(ignored)

        await model.load(isSignedIn: true)
        XCTAssertEqual(api.redeemed, ["FRIEND1"])
        XCTAssertNil(store.pendingCode)
        XCTAssertEqual(model.statusMessage, ReferralCopy.recorded)
    }

    func testOwnCodeIsNotRedeemed() async {
        let api = FakeReferralAPI()
        let store = MemoryReferralStore()
        store.pendingCode = "ab12cd"
        let model = makeModel(api: api, store: store)
        await model.load(isSignedIn: true)
        XCTAssertTrue(api.redeemed.isEmpty)
        XCTAssertNil(store.pendingCode)
        XCTAssertEqual(model.statusMessage, ReferralCopy.ownCode)
    }

    func testInvalidCodeClearsTheStashAndANetworkFailureKeepsIt() async {
        let api = FakeReferralAPI()
        let store = MemoryReferralStore()
        store.pendingCode = "FRIEND1"
        api.redeemError = ReferralError.invalidCode
        let model = makeModel(api: api, store: store)
        await model.load(isSignedIn: true)
        XCTAssertNil(store.pendingCode)
        XCTAssertEqual(model.statusMessage, ReferralCopy.rejected)

        store.pendingCode = "FRIEND2"
        api.redeemError = ReferralError.unavailable
        await model.load(isSignedIn: true)
        XCTAssertEqual(store.pendingCode, "FRIEND2")
        XCTAssertEqual(model.statusMessage, ReferralCopy.redeemLater)
    }

    func testOfferCodeStaysInertUntilSubscriptionsExist() async {
        let api = FakeReferralAPI()
        api.profile = sampleProfile(offerCode: "SAVE20")
        let inert = makeModel(api: api, rewards: .current)
        await inert.load(isSignedIn: true)
        XCTAssertFalse(inert.subscriptionsEnabled)
        XCTAssertFalse(inert.isPresentingOfferRedemption)
        XCTAssertNil(inert.offerCodeToShow)

        let enabled = makeModel(
            api: api,
            rewards: ReferralRewardPolicy(subscriptionsEnabled: true)
        )
        await enabled.load(isSignedIn: true)
        XCTAssertTrue(enabled.isPresentingOfferRedemption)
        XCTAssertEqual(enabled.offerCodeToShow, "SAVE20")
        enabled.didDismissOfferRedemption()
        XCTAssertFalse(enabled.isPresentingOfferRedemption)

        await enabled.load(isSignedIn: true)
        XCTAssertFalse(enabled.isPresentingOfferRedemption)
        XCTAssertEqual(enabled.offerCodeToShow, "SAVE20")
    }

    func testRedeemedOfferCodeRequestsTheSheetOnlyWhenEnabled() async {
        let api = FakeReferralAPI()
        api.redemption = ReferralRedemption(accepted: true, alreadyRedeemed: false, offerCode: "WELCOME1")
        let store = MemoryReferralStore()
        store.pendingCode = "FRIEND1"
        let model = makeModel(
            api: api,
            store: store,
            rewards: ReferralRewardPolicy(subscriptionsEnabled: true)
        )
        await model.load(isSignedIn: true)
        XCTAssertEqual(model.offerCodeToShow, "WELCOME1")
        XCTAssertTrue(model.isPresentingOfferRedemption)
        XCTAssertEqual(model.statusMessage, ReferralCopy.recorded)
    }

    func testSignOutDropsTheProfileAndKeepsANewPendingCode() async {
        let api = FakeReferralAPI()
        let store = MemoryReferralStore()
        let model = makeModel(api: api, store: store)
        await model.load(isSignedIn: true)
        store.pendingCode = "FRIEND1"
        await model.load(isSignedIn: false)
        XCTAssertEqual(model.phase, .signedOut)
        XCTAssertEqual(model.statusMessage, ReferralCopy.pendingSaved)
        XCTAssertEqual(store.pendingCode, "FRIEND1")
    }

    func testPayloadParsesTheCallableContract() {
        let payload: [String: Any] = [
            "code": "AB12CD",
            "shareUrl": "https://zoix.ai/r/AB12CD",
            "stats": [
                "friendsReferred": NSNumber(value: 2),
                "rewardsEarned": 1,
                "pendingRewards": 0.0
            ]
        ]
        let profile = ReferralPayload.profile(from: payload)
        XCTAssertEqual(profile?.code, "AB12CD")
        XCTAssertEqual(profile?.stats.friendsReferred, 2)
        XCTAssertEqual(profile?.stats.rewardsEarned, 1)
        XCTAssertNil(profile?.offerCode)

        var withOffer = payload
        withOffer["offerCode"] = "SAVE20"
        XCTAssertEqual(ReferralPayload.profile(from: withOffer)?.offerCode, "SAVE20")
        withOffer["offerCode"] = NSNull()
        XCTAssertNil(ReferralPayload.profile(from: withOffer)?.offerCode)

        let redemption: [String: Any] = [
            "accepted": true,
            "alreadyRedeemed": false
        ]
        XCTAssertEqual(
            ReferralPayload.redemption(from: redemption),
            ReferralRedemption(accepted: true, alreadyRedeemed: false, offerCode: nil)
        )
        XCTAssertNil(ReferralPayload.profile(from: ["code": "AB12CD"]))
        XCTAssertNil(ReferralPayload.profile(from: ["code": "no", "shareUrl": "https://zoix.ai/r/no", "stats": payload["stats"]!]))
    }

    func testReferralCopyDoesNotClaimTheAppIsFree() {
        let combined = ReferralCopy.uiStrings.joined(separator: "\n").lowercased()
        XCTAssertFalse(combined.contains("free"))
        XCTAssertFalse(combined.contains("gratuit"))
    }

    func testPendingCodeRoundTripsInUserDefaults() {
        let suite = "zoix.referral.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = UserDefaultsReferralStore(defaults: defaults)
        store.pendingCode = "AB12CD"
        XCTAssertEqual(UserDefaultsReferralStore(defaults: defaults).pendingCode, "AB12CD")
        store.pendingCode = "no"
        XCTAssertNil(store.pendingCode)
        store.pendingCode = nil
        XCTAssertNil(UserDefaultsReferralStore(defaults: defaults).pendingCode)
    }

    private func makeModel(
        api: FakeReferralAPI,
        store: MemoryReferralStore? = nil,
        rewards: ReferralRewardPolicy = .current
    ) -> ReferralModel {
        ReferralModel(api: api, store: store ?? MemoryReferralStore(), rewards: rewards)
    }

    private func sampleProfile(
        friends: Int = 0,
        earned: Int = 0,
        pending: Int = 0,
        offerCode: String? = nil
    ) -> ReferralProfile {
        ReferralProfile(
            code: "AB12CD",
            shareURL: URL(string: "https://zoix.ai/r/AB12CD")!,
            stats: ReferralStats(friendsReferred: friends, rewardsEarned: earned, pendingRewards: pending),
            offerCode: offerCode
        )
    }
}

@MainActor
private final class FakeReferralAPI: ReferralAPI {
    var profile = ReferralProfile(
        code: "AB12CD",
        shareURL: URL(string: "https://zoix.ai/r/AB12CD")!,
        stats: ReferralStats(friendsReferred: 0, rewardsEarned: 0, pendingRewards: 0),
        offerCode: nil
    )
    var redemption = ReferralRedemption(accepted: true, alreadyRedeemed: false, offerCode: nil)
    var createError: Error?
    var statsError: Error?
    var redeemError: Error?
    private(set) var createCalls = 0
    private(set) var statsCalls = 0
    private(set) var redeemed: [String] = []

    func getOrCreateReferralCode() async throws -> ReferralProfile {
        createCalls += 1
        if let createError { throw createError }
        return profile
    }

    func getReferralStats() async throws -> ReferralProfile {
        statsCalls += 1
        if let statsError { throw statsError }
        return profile
    }

    func redeemReferral(code: String) async throws -> ReferralRedemption {
        redeemed.append(code)
        if let redeemError { throw redeemError }
        return redemption
    }
}

@MainActor
private final class MemoryReferralStore: ReferralCodeStoring {
    var pendingCode: String?
}
