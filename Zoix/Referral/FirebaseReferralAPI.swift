import Foundation
import FirebaseAuth
import FirebaseCore
import FirebaseFunctions

/// Calls the referral functions in `us-central1`. Does nothing useful until
/// Firebase is configured and a member is signed in.
@MainActor
final class FirebaseReferralAPI: ReferralAPI {
    private let region = "us-central1"

    func getOrCreateReferralCode() async throws -> ReferralProfile {
        let data = try await call("getOrCreateReferralCode", payload: [:])
        guard let profile = ReferralPayload.profile(from: data) else { throw ReferralError.invalidResponse }
        return profile
    }

    func getReferralStats() async throws -> ReferralProfile {
        let data = try await call("getReferralStats", payload: [:])
        guard let profile = ReferralPayload.profile(from: data) else { throw ReferralError.invalidResponse }
        return profile
    }

    func redeemReferral(code: String) async throws -> ReferralRedemption {
        guard ReferralLink.isValidCode(code) else { throw ReferralError.invalidCode }
        let data = try await call("redeemReferral", payload: ["code": code])
        guard let redemption = ReferralPayload.redemption(from: data) else { throw ReferralError.invalidResponse }
        return redemption
    }

    private func call(_ name: String, payload: [String: String]) async throws -> Any {
        guard FirebaseApp.app() != nil else { throw ReferralError.unavailable }
        guard Auth.auth().currentUser != nil else { throw ReferralError.notSignedIn }
        do {
            let result = try await Functions.functions(region: region).httpsCallable(name).call(payload)
            return result.data
        } catch let error as ReferralError {
            throw error
        } catch {
            throw Self.classify(error)
        }
    }

    /// `invalid-argument` and `not-found` drop the stashed code. Other failures
    /// keep it so the next sign-in can try again.
    static func classify(_ error: Error) -> ReferralError {
        let nsError = error as NSError
        guard nsError.domain == FunctionsErrorDomain else { return .unavailable }
        guard let code = FunctionsErrorCode(rawValue: nsError.code) else { return .unavailable }
        switch code {
        case .unauthenticated:
            return .notSignedIn
        case .invalidArgument, .notFound, .alreadyExists, .failedPrecondition:
            return .invalidCode
        default:
            return .unavailable
        }
    }
}
