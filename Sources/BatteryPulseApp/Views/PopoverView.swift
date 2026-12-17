import BatteryPulseCore
import SwiftUI

struct PopoverView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var store: MonitorStore

    let openDashboard: () -> Void
    let openSettings: () -> Void
    let quit: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            footer
        }
        .frame(width: 360, height: 480)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    @ViewBuilder
    private var content: some View {
        if let snapshot = store.snapshot {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header(snapshot)

                    if snapshot.hasBattery, let b = snapshot.battery {
                        gaugesSection(b)
                        tilesSection(b)
                        historySection
                    } else {
                        SectionCard("Status") {
                            Text(snapshot.statusReason)
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                        }
                    }

                    if !AppEnvironment.isBundled {
                        Text("Running outside BatteryPulse.app — notifications and launch at login are unavailable.")
                            .font(.system(size: 9))
                            .foregroundColor(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(14)
            }
        } else {
            VStack(spacing: 10) {
                if store.isScanning {
                    ProgressView()
                }

                Text(store.isScanning ? "Sampling battery…" : (store.lastError ?? "No data yet"))
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                if !store.isScanning {
                    Button("Sample Again") { store.refresh() }
                        .font(.system(size: 11))
                }
            }
            .padding(20)
        }
    }

    private func header(_ snapshot: BatterySnapshot) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "battery.100.bolt")
                .font(.system(size: 24))
                .foregroundColor(.accentColor)

            VStack(alignment: .leading, spacing: 2) {
                Text(snapshot.battery?.deviceName ?? snapshot.machineModel)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)

                Text(snapshot.battery?.powerStateLabel ?? snapshot.hostName)
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }

            Spacer()

            StatusBadge(status: snapshot.status, compact: true)
        }
    }

    private func gaugesSection(_ b: BatteryMetrics) -> some View {
        SectionCard("Overview") {
            HStack(spacing: 24) {
                Spacer()
                GaugeView(
                    value: b.chargePercent,
                    label: "Charge",
                    color: HealthPalette.color(forCharge: b.chargePercent, isCharging: b.isCharging),
                    size: 86
                )
                GaugeView(
                    value: b.healthPercent,
                    label: "Health",
                    color: HealthPalette.color(forHealth: b.healthPercent),
                    size: 86
                )
                Spacer()
            }
        }
    }

    private func tilesSection(_ b: BatteryMetrics) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
            MetricTile(
                icon: "bolt.fill",
                title: "POWER",
                value: Formatters.watts(b.powerWatts),
                subtitle: "\(Formatters.voltage(b.voltageMv)) · \(b.amperageMa) mA"
            )
            MetricTile(
                icon: "thermometer",
                title: "TEMP",
                value: Formatters.temperature(b.temperatureCelsius, useFahrenheit: settings.useFahrenheit),
                subtitle: "Internal sensor",
                valueColor: HealthPalette.color(forTemperature: b.temperatureCelsius)
            )
            MetricTile(
                icon: "arrow.triangle.2.circlepath",
                title: "CYCLES",
                value: "\(b.cycleCount)",
                subtitle: b.designCycleCount.map { "Rated \($0)" } ?? "Total cycles"
            )
            MetricTile(
                icon: "clock",
                title: b.isCharging ? "TO FULL" : "REMAINING",
                value: Formatters.duration(minutes: b.timeRemainingMinutes),
                subtitle: "\(b.rawCurrentCapacityMah) / \(b.rawMaxCapacityMah) mAh"
            )
            MetricTile(
                icon: "battery.100",
                title: "CAPACITY",
                value: "\(b.rawMaxCapacityMah) mAh",
                subtitle: "Design \(b.designCapacityMah) mAh"
            )
            MetricTile(
                icon: "waveform.path.ecg",
                title: "WEAR",
                value: "\(b.wearPercent)%",
                subtitle: "\(b.healthPercent)% health",
                valueColor: HealthPalette.color(forHealth: b.healthPercent)
            )
        }
    }

    private var historySection: some View {
        SectionCard("24h Charge History") {
            HistoryChartView(samples: history.samples, mode: .charge, height: 68)
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            Button("Dashboard", action: openDashboard)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

            Spacer()

            Button { store.refresh() } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .help("Refresh")

            GitHubButton(size: 13)

            Button(action: openSettings) {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.borderless)
            .help("Settings")

            Button(action: quit) {
                Image(systemName: "power")
            }
            .buttonStyle(.borderless)
            .help("Quit BatteryPulse")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }
}
