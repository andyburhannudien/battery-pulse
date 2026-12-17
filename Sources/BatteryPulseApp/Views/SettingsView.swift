import AppKit
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var store: MonitorStore

    @State private var notificationStatus = "Unknown"
    @State private var loginEnabled = LoginItemManager.isEnabled
    @State private var loginError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                generalSection
                alertsSection
                historySection
                aboutSection
            }
            .padding(18)
        }
        .frame(width: 460, height: 620)
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear {
            loginEnabled = LoginItemManager.isEnabled
            NotificationService.authorizationStatusString { status in
                notificationStatus = status
            }
        }
    }

    private var generalSection: some View {
        SectionCard("General") {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Refresh interval")
                        .font(.system(size: 11))
                    Spacer()
                    Picker("", selection: $settings.refreshInterval) {
                        Text("15 seconds").tag(TimeInterval(15))
                        Text("30 seconds").tag(TimeInterval(30))
                        Text("60 seconds").tag(TimeInterval(60))
                        Text("5 minutes").tag(TimeInterval(300))
                        Text("Manual").tag(TimeInterval(0))
                    }
                    .labelsHidden()
                    .frame(width: 140)
                    .onChange(of: settings.refreshInterval) { _ in
                        store.restartTimer()
                    }
                }

                HStack {
                    Text("Menu bar display")
                        .font(.system(size: 11))
                    Spacer()
                    Picker("", selection: $settings.menuBarDisplay) {
                        ForEach(AppSettings.MenuBarDisplay.allCases) { option in
                            Text(option.label).tag(option)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 160)
                }

                Toggle("Use Fahrenheit (°F)", isOn: $settings.useFahrenheit)
                    .font(.system(size: 11))

                Toggle("Launch at login", isOn: $loginEnabled)
                    .font(.system(size: 11))
                    .onChange(of: loginEnabled) { newValue in
                        do {
                            try LoginItemManager.setEnabled(newValue)
                            loginError = nil
                        } catch {
                            loginEnabled = LoginItemManager.isEnabled
                            loginError = error.localizedDescription
                        }
                    }

                if let loginError = loginError {
                    Text(loginError)
                        .font(.system(size: 10))
                        .foregroundColor(.orange)
                }
            }
        }
    }

    private var alertsSection: some View {
        SectionCard("Alerts & Notifications") {
            VStack(alignment: .leading, spacing: 10) {
                InfoRow(label: "Notification Permission", value: notificationStatus)

                Toggle("Alert on low charge (≤ \(settings.lowChargeThreshold)%)", isOn: $settings.alertOnLowCharge)
                    .font(.system(size: 11))

                Toggle("Alert on high battery temperature (≥ \(Int(settings.highTempThreshold))°C)", isOn: $settings.alertOnHighTemp)
                    .font(.system(size: 11))

                Toggle("Alert when health drops to Warning or Critical", isOn: $settings.alertOnHealthDrop)
                    .font(.system(size: 11))
            }
        }
    }

    private var historySection: some View {
        SectionCard("History") {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Retention")
                        .font(.system(size: 11))
                    Spacer()
                    Picker("", selection: $settings.historyRetentionHours) {
                        Text("12 hours").tag(12)
                        Text("24 hours").tag(24)
                        Text("7 days").tag(168)
                    }
                    .labelsHidden()
                    .frame(width: 140)
                }

                HStack {
                    Text("\(history.samples.count) samples stored")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    Spacer()
                    Button("Clear History") {
                        history.clear()
                    }
                    .font(.system(size: 11))
                }
            }
        }
    }

    private var aboutSection: some View {
        SectionCard("About BatteryPulse") {
            VStack(alignment: .leading, spacing: 8) {
                InfoRow(label: "Version", value: "1.0.0")
                InfoRow(label: "Bundle ID", value: "dev.batterypulse.app")
                HStack {
                    Text("Repository")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                    Spacer()
                    GitHubButton(size: 14)
                }
            }
        }
    }
}
