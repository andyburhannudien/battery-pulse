import SwiftUI

enum DashboardSection: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case health = "Health & Cycles"
    case power = "Power & Thermal"
    case adapter = "Charger & Adapter"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .overview: return "square.grid.2x2"
        case .health: return "heart.text.square"
        case .power: return "bolt.fill"
        case .adapter: return "powerplug"
        }
    }
}

struct SidebarView: View {
    @Binding var selection: DashboardSection

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("BATTERY")
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.8)
                .foregroundColor(.secondary)
                .padding(.horizontal, 10)
                .padding(.top, 12)
                .padding(.bottom, 4)

            ForEach(DashboardSection.allCases) { section in
                let isSelected = selection == section
                Button {
                    selection = section
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: section.icon)
                            .frame(width: 16)
                        Text(section.rawValue)
                            .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .foregroundColor(isSelected ? .accentColor : .primary)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(isSelected ? Color.accentColor.opacity(0.14) : Color.clear)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            Spacer()
        }
        .padding(.horizontal, 8)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
    }
}
