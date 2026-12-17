import BatteryPulseCore
import SwiftUI

struct OverviewDetailView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var history: HistoryStore
    let snapshot: BatterySnapshot

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if snapshot.hasBattery, let b = snapshot.battery {
                    SectionCard("Summary") {
                        HStack(spacing: 28) {
                            GaugeView(
                                value: b.chargePercent,
                                label: "Charge",
                                color: HealthPalette.color(forCharge: b.chargePercent, isCharging: b.isCharging),
                                size: 96
                            )
                            GaugeView(
                                value: b.healthPercent,
                                label: "Health",
                                color: HealthPalette.color(forHealth: b.healthPercent),
                                size: 96
                            )

                            VStack(alignment: .leading, spacing: 6) {
                                InfoRow(label: "State", value: b.powerStateLabel)
                                InfoRow(label: "Capacity", value: "\(b.rawCurrentCapacityMah) / \(b.rawMaxCapacityMah) mAh")
                                InfoRow(label: "Cycles", value: "\(b.cycleCount)\(b.designCycleCount.map { " / \($0)" } ?? "")")
                                InfoRow(
                                    label: "Temperature",
                                    value: Formatters.temperature(b.temperatureCelsius, useFahrenheit: settings.useFahrenheit),
                                    valueColor: HealthPalette.color(forTemperature: b.temperatureCelsius)
                                )
                            }
                        }
                    }

                    SectionCard("Diagnostic Summary") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(snapshot.statusReason)
                                .font(.system(size: 12))

                            ForEach(snapshot.recommendations, id: \.self) { rec in
                                HStack(alignment: .top, spacing: 6) {
                                    Text("•")
                                        .foregroundColor(.secondary)
                                    Text(rec)
                                        .font(.system(size: 11))
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }

                    SectionCard("24-Hour Charge History") {
                        HistoryChartView(samples: history.samples, mode: .charge, height: 120)
                    }
                } else {
                    SectionCard("Hardware") {
                        VStack(alignment: .leading, spacing: 8) {
                            InfoRow(label: "Mac Model", value: snapshot.machineModel)
                            InfoRow(label: "Host", value: snapshot.hostName)
                            Text(snapshot.statusReason)
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                                .padding(.top, 4)
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}
