import Foundation

enum LoginItemManager {
    private static let label = "dev.batterypulse.app"

    private static var plistURL: URL? {
        FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first?
            .appendingPathComponent("LaunchAgents", isDirectory: true)
            .appendingPathComponent("\(label).plist")
    }

    static var isEnabled: Bool {
        guard let url = plistURL else { return false }
        return FileManager.default.fileExists(atPath: url.path)
    }

    static func setEnabled(_ enabled: Bool) throws {
        guard let url = plistURL else { return }
        if enabled {
            guard AppEnvironment.isBundled, let executable = Bundle.main.executablePath else {
                throw NSError(
                    domain: label,
                    code: 1,
                    userInfo: [NSLocalizedDescriptionKey: "Launch at login requires running from BatteryPulse.app."]
                )
            }
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let plist: [String: Any] = [
                "Label": label,
                "ProgramArguments": [executable],
                "RunAtLoad": true,
                "KeepAlive": false
            ]
            let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            try data.write(to: url, options: .atomic)
        } else if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }
}
