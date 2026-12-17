import BatteryPulseCore
import SwiftUI

struct AdapterDetailView: View {
    let snapshot: BatterySnapshot

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                SectionCard("Power Adapter") {
                    if let adapter = snapshot.adapter, adapter.isConnected {
                        VStack(spacing: 8) {
                            InfoRow(label: "Connection", value: "Connected", valueColor: .green)
                            InfoRow(label: "Adapter Name", value: adapter.name ?? "External Power Adapter")
                            InfoRow(label: "Rated Wattage", value: adapter.watts.map { "\($0) W" } ?? "—")
                            if let voltage = adapter.voltageMv {
                                InfoRow(label: "Adapter Voltage", value: Formatters.voltage(voltage))
                            }
                            if let current = adapter.currentMa {
                                InfoRow(label: "Adapter Current", value: "\(current) mA")
                            }
                            if let id = adapter.adapterID {
                                InfoRow(label: "Adapter ID", value: "\(id)")
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            InfoRow(label: "Connection", value: "Disconnected (On Battery)")
                            Text("Connect a USB-C or MagSafe power adapter to inspect charger wattage and negotiation details.")
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}
