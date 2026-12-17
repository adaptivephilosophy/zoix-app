import Foundation
import Observation

enum ReferralPhase: Equatable {
    case loading
    case signedOut
    case ready(ReferralProfile)
    case failed(String)
}

/// Loads the member's referral code, redeems a stashed link after sign-in,
/// and asks for Apple's offer-code sheet only when subscriptions are enabled.
@MainActor
@Observable
final class ReferralModel {
    private(set) var phase: ReferralPhase = .loading
    private(set) var statusMessage: String?
    /// The offer code to show, only when subscription rewards are enabled.
    private(set) var offerCodeToShow: String?
    var isPresentingOfferRedemption = false

    var subscriptionsEnabled: Bool { rewards.subscriptionsEnabled }

    private let api: ReferralAPI
    private let store: ReferralCodeStoring
    private let rewards: ReferralRewardPolicy
    private var hasLoadedProfile = false
    private var presentedOfferCodes: Set<String> = []
    private var redeemInFlightCode: String?
    private var tail: Task<Void, Never>?
    private var loadTicket = 0

    init(api: ReferralAPI, store: ReferralCodeStoring, rewards: ReferralRewardPolicy = .current) {
        self.api = api
        self.store = store
        self.rewards = rewards
    }

    func load(isSignedIn: Bool) async {
        await enqueue { await self.performLoad(isSignedIn: isSignedIn) }
    }

    /// Stashes a `https://zoix.ai/r/CODE` link. Returns false for every other URL.
    /// The write happens before this method returns, so a later sign-in can redeem it.
    @discardableResult
    func noteLink(_ url: URL) -> Bool {
        guard let code = ReferralLink.code(in: url) else { return false }
        store.pendingCode = code
        return true
    }

    /// Stashes a referral link. A signed-in member redeems it after their own code has loaded.
    @discardableResult
    func receive(_ url: URL, isSignedIn: Bool) async -> Bool {
        guard noteLink(url) else { return false }
        if isSignedIn {
            await load(isSignedIn: true)
        } else {
            statusMessage = ReferralCopy.pendingSaved
        }
        return true
    }

    func didDismissOfferRedemption() {
        isPresentingOfferRedemption = false
    }

    private func enqueue(_ work: @escaping @MainActor () async -> Void) async {
        loadTicket += 1
        let mine = loadTicket
        let previous = tail
        let task = Task { @MainActor in
            await previous?.value
            await work()
        }
        tail = task
        await task.value
        if loadTicket == mine {
            tail = nil
        }
    }

    private func performLoad(isSignedIn: Bool) async {
        guard isSignedIn else {
            hasLoadedProfile = false
            presentedOfferCodes = []
            offerCodeToShow = nil
            isPresentingOfferRedemption = false
            phase = .signedOut
            statusMessage = store.pendingCode == nil ? nil : ReferralCopy.pendingSaved
            return
        }

        let refreshing = hasLoadedProfile
        if !refreshing {
            phase = .loading
        }
        do {
            let profile = try await refreshing ? api.getReferralStats() : api.getOrCreateReferralCode()
            hasLoadedProfile = true
            phase = .ready(profile)
            considerOffer(profile.offerCode)
            if store.pendingCode == nil, statusMessage == ReferralCopy.pendingSaved {
                statusMessage = nil
            }
            await redeemPending(ownCode: profile.code)
        } catch let error as ReferralError {
            applyFailure(error, refreshing: refreshing)
        } catch {
            applyFailure(.unavailable, refreshing: refreshing)
        }
    }

    private func applyFailure(_ error: ReferralError, refreshing: Bool) {
        if error == .notSignedIn {
            hasLoadedProfile = false
            phase = .signedOut
            return
        }
        if refreshing, case .ready = phase {
            statusMessage = ReferralCopy.refreshFailed
            return
        }
        phase = .failed(ReferralCopy.loadFailed)
    }

    private func redeemPending(ownCode: String) async {
        guard let pending = store.pendingCode else { return }
        if pending.caseInsensitiveCompare(ownCode) == .orderedSame {
            store.pendingCode = nil
            statusMessage = ReferralCopy.ownCode
            return
        }
        if redeemInFlightCode == pending { return }
        redeemInFlightCode = pending
        defer {
            if redeemInFlightCode == pending {
                redeemInFlightCode = nil
            }
        }
        do {
            let result = try await api.redeemReferral(code: pending)
            guard store.pendingCode == pending else { return }
            if result.accepted || result.alreadyRedeemed {
                store.pendingCode = nil
                statusMessage = result.alreadyRedeemed ? ReferralCopy.alreadyRecorded : ReferralCopy.recorded
                considerOffer(result.offerCode)
            } else {
                store.pendingCode = nil
                statusMessage = ReferralCopy.rejected
            }
        } catch ReferralError.invalidCode {
            if store.pendingCode == pending {
                store.pendingCode = nil
            }
            statusMessage = ReferralCopy.rejected
        } catch {
            statusMessage = ReferralCopy.redeemLater
        }
    }

    private func considerOffer(_ code: String?) {
        guard rewards.subscriptionsEnabled, let code, !code.isEmpty else { return }
        offerCodeToShow = code
        guard !presentedOfferCodes.contains(code) else { return }
        presentedOfferCodes.insert(code)
        isPresentingOfferRedemption = true
    }
}

@MainActor
enum ReferralRuntime {
    static let model = ReferralModel(
        api: FirebaseReferralAPI(),
        store: UserDefaultsReferralStore()
    )

    /// Saves a referral link before returning. Other URLs are left for the caller.
    static func open(_ url: URL) -> Bool {
        guard model.noteLink(url) else { return false }
        let signedIn = PushRuntime.controller.isSignedIn
        Task { await model.load(isSignedIn: signedIn) }
        return true
    }
}
