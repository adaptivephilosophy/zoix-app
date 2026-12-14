import SwiftUI
import UIKit

struct NotificationSettingsView: View {
    var controller: NotificationController
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            List {
                masterSection
                timeSection
                dailySection
                streakSection
                encouragementSection
            }
            .scrollContentBackground(.hidden)
            .background(ZoixPalette.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(ZoixPalette.primaryText)
                }
            }
            .zoixScreen()
            .task {
                await controller.refresh()
            }
        }
    }

    private var masterSection: some View {
        Section {
            Toggle("Notifications", isOn: masterBinding)
                .foregroundStyle(ZoixPalette.primaryText)
                .tint(ZoixPalette.cyan)
                .listRowBackground(ZoixPalette.background)
                .accessibilityIdentifier("settings-master")
            if controller.authorization == .denied {
                Text(NotificationCopy.deniedExplanation)
                    .font(.footnote)
                    .foregroundStyle(ZoixPalette.primaryText)
                    .listRowBackground(ZoixPalette.background)
                Button("Open iOS Settings") {
                    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                    openURL(url)
                }
                .foregroundStyle(ZoixPalette.primaryText)
                .listRowBackground(ZoixPalette.background)
                .accessibilityIdentifier("settings-open-ios-settings")
            }
        } footer: {
            footer(NotificationCopy.masterFooter)
        }
    }

    private var timeSection: some View {
        Section {
            DatePicker("Time", selection: reminderBinding, displayedComponents: .hourAndMinute)
                .foregroundStyle(ZoixPalette.primaryText)
                .tint(ZoixPalette.primaryText)
                .disabled(!controller.settings.masterEnabled)
                .listRowBackground(ZoixPalette.background)
                .accessibilityIdentifier("settings-reminder-time")
        } footer: {
            footer(NotificationCopy.timeFooter)
        }
    }

    private var dailySection: some View {
        Section {
            Toggle("Daily writing reminder", isOn: dailyBinding)
                .foregroundStyle(ZoixPalette.primaryText)
                .tint(ZoixPalette.cyan)
                .disabled(!controller.settings.masterEnabled)
                .listRowBackground(ZoixPalette.background)
                .accessibilityIdentifier("settings-daily-reminder")
        } footer: {
            footer(NotificationCopy.dailyFooter)
        }
    }

    private var streakSection: some View {
        Section {
            LabeledContent("Current streak") {
                Text(controller.streakSummary)
                    .foregroundStyle(ZoixPalette.primaryText)
            }
            .foregroundStyle(ZoixPalette.primaryText)
            .listRowBackground(ZoixPalette.background)
            .accessibilityIdentifier("settings-streak-count")
            Toggle("Streak alerts", isOn: streakBinding)
                .foregroundStyle(ZoixPalette.primaryText)
                .tint(ZoixPalette.cyan)
                .disabled(!controller.settings.masterEnabled)
                .listRowBackground(ZoixPalette.background)
                .accessibilityIdentifier("settings-streak")
        } footer: {
            footer(NotificationCopy.streakFooter)
        }
    }

    private var encouragementSection: some View {
        Section {
            Toggle("Encouragement", isOn: motivationalBinding)
                .foregroundStyle(ZoixPalette.primaryText)
                .tint(ZoixPalette.cyan)
                .disabled(!controller.settings.masterEnabled)
                .listRowBackground(ZoixPalette.background)
                .accessibilityIdentifier("settings-motivational")
        } footer: {
            footer(NotificationCopy.motivationalFooter)
        }
    }

    private func footer(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(ZoixPalette.primaryText)
    }

    private var masterBinding: Binding<Bool> {
        Binding(
            get: { controller.settings.masterEnabled },
            set: { enabled in Task { await controller.setMasterEnabled(enabled) } }
        )
    }

    private var dailyBinding: Binding<Bool> {
        Binding(
            get: { controller.settings.dailyReminderEnabled },
            set: { enabled in Task { await controller.setDailyReminderEnabled(enabled) } }
        )
    }

    private var streakBinding: Binding<Bool> {
        Binding(
            get: { controller.settings.streakAlertsEnabled },
            set: { enabled in Task { await controller.setStreakAlertsEnabled(enabled) } }
        )
    }

    private var motivationalBinding: Binding<Bool> {
        Binding(
            get: { controller.settings.motivationalEnabled },
            set: { enabled in Task { await controller.setMotivationalEnabled(enabled) } }
        )
    }

    private var reminderBinding: Binding<Date> {
        Binding(
            get: { controller.reminderDate },
            set: { date in Task { await controller.setReminderTime(date) } }
        )
    }
}
