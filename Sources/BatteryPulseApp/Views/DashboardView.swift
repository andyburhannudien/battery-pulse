import BatteryPulseCore
import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: MonitorStore
    @State private var selection: DashboardSection = .overview

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()

            if let snapshot = store.snapshot {
                HSplitView {
                    SidebarView(selection: $selection)
                        .frame(minWidth: 200, idealWidth: 220, maxWidth: 280)

                    detail(snapshot)
                        .frame(minWidth: 640, maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                emptyState
            }
        }
        .frame(minWidth: 900, minHeight: 600)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "battery.100.bolt")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.accentColor)

            VStack(alignment: .leading, spacing: 1) {
                Text("BatteryPulse")
                    .font(.system(size: 14, weight: .semibold))
                Text("Updated \(Formatters.relative(store.lastUpdated))")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }

            Spacer()

            if let snapshot = store.snapshot {
                StatusBadge(status: snapshot.status)
                    .padding(.trailing, 4)
            }

            if store.isScanning {
                ProgressView().controlSize(.small)
            }

            Button { store.refresh() } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }

            Button {
                if let snapshot = store.snapshot {
                    ReportExporter.copyJSON(for: snapshot)
                }
            } label: {
                Label("Copy JSON", systemImage: "doc.on.doc")
            }
            .disabled(store.snapshot == nil)

            Button {
                if let snapshot = store.snapshot {
                    ReportExporter.exportJSON(for: snapshot)
                }
            } label: {
                Label("Export", systemImage: "square.and.arrow.down")
            }
            .disabled(store.snapshot == nil)

            GitHubButton(size: 14)

            Button {
                NotificationCenter.default.post(name: .batteryPulseShowSettings, object: nil)
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
        }
        .buttonStyle(.borderless)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    @ViewBuilder
    private func detail(_ snapshot: BatterySnapshot) -> some View {
        switch selection {
        case .overview:
            OverviewDetailView(snapshot: snapshot)
        case .health:
            HealthDetailView(snapshot: snapshot)
        case .power:
            PowerDetailView(snapshot: snapshot)
        case .adapter:
            AdapterDetailView(snapshot: snapshot)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            if store.isScanning {
                ProgressView()
            }
            Text(store.isScanning ? "Sampling battery telemetry…" : "No battery data available")
                .font(.system(size: 13))
                .foregroundColor(.secondary)
            Button("Refresh") { store.refresh() }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
