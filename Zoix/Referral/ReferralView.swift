import StoreKit
import SwiftUI

struct ReferralView: View {
    @Bindable var model: ReferralModel
    var push: RemotePushController
    @State private var accountBusy = false

    var body: some View {
        List {
            switch model.phase {
            case .loading:
                loadingSection
            case .signedOut:
                signedOutSection
            case .failed(let message):
                failedSection(message)
            case .ready(let profile):
                readySection(profile)
            }
        }
        .scrollContentBackground(.hidden)
        .background(ZoixPalette.background)
        .navigationTitle(ReferralCopy.screenTitle)
        .navigationBarTitleDisplayMode(.inline)
        .zoixScreen()
        .task {
            await model.load(isSignedIn: push.isSignedIn)
        }
        .refreshable {
            await model.load(isSignedIn: push.isSignedIn)
        }
        .modifier(OfferCodeSheetModifier(
            isPresented: $model.isPresentingOfferRedemption,
            enabled: model.subscriptionsEnabled,
            onDismiss: { model.didDismissOfferRedemption() }
        ))
    }

    private var loadingSection: some View {
        Section {
            ProgressView(ReferralCopy.loading)
                .foregroundStyle(ZoixPalette.primaryText)
                .listRowBackground(ZoixPalette.background)
                .accessibilityIdentifier("referral-loading")
        }
    }

    private var signedOutSection: some View {
        Section {
            Text(ReferralCopy.signedOut)
                .foregroundStyle(ZoixPalette.primaryText)
                .listRowBackground(ZoixPalette.background)
                .accessibilityIdentifier("referral-signed-out")
            if push.isConfigured {
                Button(ReferralCopy.signIn) {
                    guard !accountBusy else { return }
                    accountBusy = true
                    Task {
                        await push.signIn()
                        await model.load(isSignedIn: push.isSignedIn)
                        accountBusy = false
                    }
                }
                .foregroundStyle(ZoixPalette.primaryText)
                .disabled(accountBusy)
                .listRowBackground(ZoixPalette.background)
                .accessibilityIdentifier("referral-sign-in")
            } else {
                Text(ReferralCopy.signInUnavailable)
                    .foregroundStyle(ZoixPalette.primaryText)
                    .listRowBackground(ZoixPalette.background)
                    .accessibilityIdentifier("referral-sign-in-unavailable")
            }
            if let statusMessage = model.statusMessage {
                status(statusMessage)
            }
        } footer: {
            footer(ReferralCopy.settingsFooter)
        }
    }

    private func failedSection(_ message: String) -> some View {
        Section {
            Text(message)
                .foregroundStyle(ZoixPalette.primaryText)
                .listRowBackground(ZoixPalette.background)
                .accessibilityIdentifier("referral-error")
            Button(ReferralCopy.tryAgain) {
                Task { await model.load(isSignedIn: push.isSignedIn) }
            }
            .foregroundStyle(ZoixPalette.primaryText)
            .listRowBackground(ZoixPalette.background)
            .accessibilityIdentifier("referral-try-again")
        }
    }

    private func readySection(_ profile: ReferralProfile) -> some View {
        Section {
            LabeledContent(ReferralCopy.yourCode) {
                Text(profile.code)
                    .font(.body.monospaced().weight(.semibold))
                    .textSelection(.enabled)
            }
            .foregroundStyle(ZoixPalette.primaryText)
            .listRowBackground(ZoixPalette.background)
            .accessibilityIdentifier("referral-code")

            ShareLink(
                item: profile.shareURL,
                subject: Text(ReferralCopy.shareSubject),
                message: Text(ReferralCopy.shareMessage)
            ) {
                Label(ReferralCopy.share, systemImage: "square.and.arrow.up")
            }
            .foregroundStyle(ZoixPalette.primaryText)
            .listRowBackground(ZoixPalette.background)
            .accessibilityIdentifier("referral-share")

            count(ReferralCopy.friendsReferred, profile.stats.friendsReferred, "referral-friends")
            count(ReferralCopy.rewardsEarned, profile.stats.rewardsEarned, "referral-rewards")
            count(ReferralCopy.rewardsPending, profile.stats.pendingRewards, "referral-pending")

            if let offerCode = model.offerCodeToShow {
                LabeledContent(ReferralCopy.offerCodeLabel) {
                    Text(offerCode)
                        .font(.body.monospaced())
                        .textSelection(.enabled)
                }
                .foregroundStyle(ZoixPalette.primaryText)
                .listRowBackground(ZoixPalette.background)
                .accessibilityIdentifier("referral-offer-code")
                Text(ReferralCopy.offerCodeHint)
                    .font(.footnote)
                    .foregroundStyle(ZoixPalette.primaryText)
                    .listRowBackground(ZoixPalette.background)
                Button(ReferralCopy.redeemOffer) {
                    model.isPresentingOfferRedemption = true
                }
                .foregroundStyle(ZoixPalette.primaryText)
                .listRowBackground(ZoixPalette.background)
                .accessibilityIdentifier("referral-redeem-offer")
            }

            if let statusMessage = model.statusMessage {
                status(statusMessage)
            }
        } footer: {
            footer(model.subscriptionsEnabled ? ReferralCopy.subscriptionFooter : ReferralCopy.trackingOnlyFooter)
        }
    }

    private func count(_ title: String, _ value: Int, _ identifier: String) -> some View {
        LabeledContent(title) {
            Text("\(value)")
                .monospacedDigit()
        }
        .foregroundStyle(ZoixPalette.primaryText)
        .listRowBackground(ZoixPalette.background)
        .accessibilityIdentifier(identifier)
    }

    private func status(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(ZoixPalette.primaryText)
            .listRowBackground(ZoixPalette.background)
            .accessibilityIdentifier("referral-status")
    }

    private func footer(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(ZoixPalette.primaryText)
    }
}

/// Apple's offer-code sheet. Attached only when a subscription product exists.
/// Zoix ships with `ReferralRewardPolicy.current.subscriptionsEnabled == false`,
/// so this modifier leaves the screen unchanged.
private struct OfferCodeSheetModifier: ViewModifier {
    @Binding var isPresented: Bool
    var enabled: Bool
    var onDismiss: () -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if enabled {
            content.offerCodeRedemption(isPresented: $isPresented) { _ in
                onDismiss()
            }
        } else {
            content
        }
    }
}
