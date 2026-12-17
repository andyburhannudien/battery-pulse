import AppKit
import BatteryPulseCore
import Foundation
import UniformTypeIdentifiers

enum ReportExporter {
    static func jsonString(for snapshot: BatterySnapshot) -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(snapshot) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func copyJSON(for snapshot: BatterySnapshot) {
        guard let json = jsonString(for: snapshot) else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(json, forType: .string)
    }

    @MainActor
    static func exportJSON(for snapshot: BatterySnapshot) {
        guard let json = jsonString(for: snapshot) else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "batterypulse-report.json"
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            try? json.write(to: url, atomically: true, encoding: .utf8)
        }
    }
}
