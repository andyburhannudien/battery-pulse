import BatteryPulseCore
import SwiftUI

struct HealthDetailView: View {
    let snapshot: BatterySnapshot

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let b = snapshot.battery {
                    SectionCard("Capacity & Wear") {
                        VStack(spacing: 8) {
                            InfoRow(label: "Health Grade", value: b.healthGrade.rawValue, valueColor: HealthPalette.color(for: b.healthGrade))
                            InfoRow(label: "Maximum Capacity", value: "\(b.healthPercent)%")
                            InfoRow(label: "Battery Wear", value: "\(b.wearPercent)%")
                            InfoRow(label: "Current Charge", value: "\(b.rawCurrentCapacityMah) mAh")
                            InfoRow(label: "Full Charge Capacity", value: "\(b.rawMaxCapacityMah) mAh")
                            InfoRow(label: "Design Capacity", value: "\(b.designCapacityMah) mAh")
                        }
                    }

                    SectionCard("Cycle Count & Identity") {
                        VStack(spacing: 8) {
                            InfoRow(label: "Cycle Count", value: "\(b.cycleCount)")
                            if let rated = b.designCycleCount {
                                InfoRow(label: "Rated Design Cycles", value: "\(rated)")
                            }
                            InfoRow(label: "Manufacturer", value: b.manufacturer ?? "—")
                            InfoRow(label: "Device Name", value: b.deviceName ?? "—")
                            InfoRow(label: "Serial Number", value: b.serialNumber ?? "—")
                            InfoRow(
                                label: "Permanent Failure Status",
                                value: b.permanentFailureStatus == 0 ? "None (0)" : "Fault (\(b.permanentFailureStatus))",
                                valueColor: b.permanentFailureStatus == 0 ? .green : .red
                            )
                        }
                    }
                } else {
                    SectionCard("Health & Cycles") {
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
