import SwiftUI

/// Shown before `requestAuthorization`. Not now does not ask iOS for permission.
struct NotificationExplainerView: View {
    var controller: NotificationController
    @State private var didChoose = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(NotificationCopy.explainerIntro)
                        .font(.body)
                        .foregroundStyle(ZoixPalette.primaryText)
                    point(NotificationCopy.explainerDailyTitle, NotificationCopy.explainerDailyBody)
                    point(NotificationCopy.explainerStreakTitle, NotificationCopy.explainerStreakBody)
                    point(NotificationCopy.explainerEncouragementTitle, NotificationCopy.explainerEncouragementBody)
                    point(NotificationCopy.explainerFoundationTitle, NotificationCopy.explainerFoundationBody)
                    Text(NotificationCopy.explainerClosing)
                        .font(.body)
                        .foregroundStyle(ZoixPalette.primaryText)
                    Button("Allow notifications") {
                        guard !didChoose else { return }
                        didChoose = true
                        Task { await controller.allowFromExplainer() }
                    }
                    .buttonStyle(ZoixFillButtonStyle())
                    .disabled(didChoose)
                    .accessibilityIdentifier("notification-allow")
                    Button("Not now") {
                        guard !didChoose else { return }
                        didChoose = true
                        controller.declineExplainer()
                    }
                    .font(.body)
                    .foregroundStyle(ZoixPalette.primaryText)
                    .disabled(didChoose)
                    .accessibilityIdentifier("notification-not-now")
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .zoixScreen()
            .accessibilityIdentifier("notification-explainer")
        }
    }

    private func point(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)
                .foregroundStyle(ZoixPalette.primaryText)
            Text(body)
                .font(.body)
                .foregroundStyle(ZoixPalette.primaryText)
        }
    }

}
