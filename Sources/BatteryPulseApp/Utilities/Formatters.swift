import Foundation

enum Formatters {
    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter
    }()

    static func relative(_ date: Date?) -> String {
        guard let date = date else { return "never" }
        return relativeFormatter.localizedString(for: date, relativeTo: Date())
    }

    static func temperature(_ celsius: Double, useFahrenheit: Bool) -> String {
        if useFahrenheit {
            let f = celsius * 9.0 / 5.0 + 32.0
            return String(format: "%.1f°F", f)
        }
        return String(format: "%.1f°C", celsius)
    }

    static func watts(_ watts: Double) -> String {
        String(format: "%+.1f W", watts)
    }

    static func duration(minutes: Int?) -> String {
        guard let minutes = minutes, minutes > 0 else { return "—" }
        let hours = minutes / 60
        let mins = minutes % 60
        if hours > 0 {
            return "\(hours)h \(mins)m"
        }
        return "\(mins)m"
    }

    static func voltage(_ mv: Int) -> String {
        String(format: "%.2f V", Double(mv) / 1000.0)
    }
}
