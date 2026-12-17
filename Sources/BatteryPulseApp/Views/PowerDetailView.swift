import BatteryPulseCore
import SwiftUI

struct PowerDetailView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var history: HistoryStore
    let snapshot: BatterySnapshot

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let b = snapshot.battery {
                    SectionCard("Electrical Telemetry") {
                        VStack(spacing: 8) {
                            InfoRow(label: "Power Draw / Charge", value: Formatters.watts(b.powerWatts))
                            InfoRow(label: "Voltage", value: "\(Formatters.voltage(b.voltageMv)) (\(b.voltageMv) mV)")
                            InfoRow(label: "Amperage", value: "\(b.amperageMa) mA")
                            InfoRow(label: "Charging", value: b.isCharging ? "Yes" : "No")
                            InfoRow(label: "Time Estimate", value: Formatters.duration(minutes: b.timeRemainingMinutes))
                        }
                    }

                    SectionCard("Thermal Telemetry") {
                        VStack(spacing: 8) {
                            InfoRow(
                                label: "Battery Temperature",
                                value: Formatters.temperature(b.temperatureCelsius, useFahrenheit: settings.useFahrenheit),
                                valueColor: HealthPalette.color(forTemperature: b.temperatureCelsius)
                            )
                        }
                    }

                    SectionCard("24-Hour Temperature History") {
                        HistoryChartView(
                            samples: history.samples,
                            mode: .temperature(useFahrenheit: settings.useFahrenheit),
                            height: 120
                        )
                    }
                } else {
                    SectionCard("Power & Thermal") {
                        Text("No internal battery telemetry available on this Mac.")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(20)
        }
    }
}
