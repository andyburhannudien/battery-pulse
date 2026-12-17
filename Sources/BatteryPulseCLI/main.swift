import BatteryPulseCore
import Foundation

enum Ansi {
    static let reset = "\u{001B}[0m"
    static let bold = "\u{001B}[1m"
    static let dim = "\u{001B}[2m"

    static let red = "\u{001B}[31m"
    static let green = "\u{001B}[32m"
    static let yellow = "\u{001B}[33m"
    static let blue = "\u{001B}[34m"
    static let cyan = "\u{001B}[36m"

    static let bgGreen = "\u{001B}[42m\u{001B}[30m"
    static let bgYellow = "\u{001B}[43m\u{001B}[30m"
    static let bgRed = "\u{001B}[41m\u{001B}[37m"
}

func progressBar(_ percentage: Int, width: Int = 26, invertWarning: Bool = false) -> String {
    let clamped = min(100, max(0, percentage))
    let filled = Int(round(Double(clamped) / 100.0 * Double(width)))
    let empty = max(0, width - filled)
    let color: String
    if invertWarning {
        color = clamped >= 80 ? Ansi.green : (clamped >= 60 ? Ansi.yellow : Ansi.red)
    } else {
        color = clamped <= 15 ? Ansi.red : (clamped <= 30 ? Ansi.yellow : Ansi.green)
    }
    return "\(color)\(String(repeating: "█", count: filled))\(Ansi.dim)\(String(repeating: "░", count: empty))\(Ansi.reset)"
}

func statusBadge(_ status: BatteryStatus) -> String {
    switch status {
    case .excellent, .good:
        return "\(Ansi.bgGreen) \(status.rawValue) \(Ansi.reset)"
    case .fair, .warning:
        return "\(Ansi.bgYellow) \(status.rawValue) \(Ansi.reset)"
    case .critical:
        return "\(Ansi.bgRed) \(status.rawValue) \(Ansi.reset)"
    case .unavailable:
        return "\(Ansi.dim)[\(status.rawValue)]\(Ansi.reset)"
    }
}

func formatDuration(minutes: Int?) -> String {
    guard let minutes = minutes, minutes > 0 else { return "—" }
    let hours = minutes / 60
    let mins = minutes % 60
    if hours > 0 {
        return "\(hours)h \(mins)m"
    }
    return "\(mins)m"
}

func renderDashboard(_ snapshot: BatterySnapshot) {
    print("\(Ansi.bold)BatteryPulse\(Ansi.reset) \(Ansi.dim)· \(snapshot.machineModel) (\(snapshot.hostName))\(Ansi.reset)  \(statusBadge(snapshot.status))")
    print(String(repeating: "─", count: 64))

    guard snapshot.hasBattery, let b = snapshot.battery else {
        print("\(Ansi.yellow)No internal battery detected.\(Ansi.reset)")
        if let adapter = snapshot.adapter, adapter.isConnected {
            print("Power Adapter: \(adapter.name ?? "Connected") (\(adapter.watts.map { "\($0)W" } ?? "—"))")
        }
        print("\n\(Ansi.dim)\(snapshot.statusReason)\(Ansi.reset)")
        return
    }

    print("Charge    \(progressBar(b.chargePercent))  \(Ansi.bold)\(b.chargePercent)%\(Ansi.reset)  (\(b.powerStateLabel))")
    print("Health    \(progressBar(b.healthPercent, invertWarning: true))  \(Ansi.bold)\(b.healthPercent)%\(Ansi.reset)  (\(b.wearPercent)% wear)")
    print("")
    print(String(format: "Capacity  %d / %d mAh  (Design: %d mAh)", b.rawCurrentCapacityMah, b.rawMaxCapacityMah, b.designCapacityMah))
    print("Cycles    \(b.cycleCount)\(b.designCycleCount.map { " / \($0) rated" } ?? "")")
    print(String(format: "Temp      %.1f°C (%.1f°F)", b.temperatureCelsius, b.temperatureFahrenheit))
    print(String(format: "Power     %+.2f W  (%d mV, %d mA)", b.powerWatts, b.voltageMv, b.amperageMa))
    print("Time      \(formatDuration(minutes: b.timeRemainingMinutes))")

    if let adapter = snapshot.adapter {
        if adapter.isConnected {
            let watts = adapter.watts.map { "\($0)W" } ?? "Unknown W"
            print("Adapter   \(adapter.name ?? "External Power") · \(watts)")
        } else {
            print("Adapter   Disconnected (On Battery)")
        }
    }

    print("")
    print("\(Ansi.dim)\(snapshot.statusReason)\(Ansi.reset)")
    for rec in snapshot.recommendations {
        print("  • \(rec)")
    }
}

func printJSON(_ snapshot: BatterySnapshot) {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    encoder.dateEncodingStrategy = .iso8601
    if let data = try? encoder.encode(snapshot), let json = String(data: data, encoding: .utf8) {
        print(json)
    }
}

func printHelp() {
    print("""
    batterypulse - Battery health and power monitoring for macOS

    USAGE:
      batterypulse              Display battery dashboard in terminal
      batterypulse --json       Output structured JSON snapshot
      batterypulse --watch [s]  Refresh every N seconds (default: 5)
      batterypulse --help       Show this help message
    """)
}

let args = Array(CommandLine.arguments.dropFirst())
if args.contains("--help") || args.contains("-h") {
    printHelp()
    exit(0)
}

let asJSON = args.contains("--json")
if let watchIndex = args.firstIndex(of: "--watch") {
    let interval: UInt32
    if watchIndex + 1 < args.count, let parsed = UInt32(args[watchIndex + 1]), parsed > 0 {
        interval = parsed
    } else {
        interval = 5
    }
    while true {
        let snapshot = BatterySampler.sample()
        if asJSON {
            printJSON(snapshot)
        } else {
            print("\u{001B}[2J\u{001B}[H", terminator: "")
            renderDashboard(snapshot)
        }
        fflush(stdout)
        sleep(interval)
    }
} else {
    let snapshot = BatterySampler.sample()
    if asJSON {
        printJSON(snapshot)
    } else {
        renderDashboard(snapshot)
    }
}
