import Foundation

@MainActor
final class AppEnvironment: ObservableObject {
    nonisolated static var isBundled: Bool {
        Bundle.main.bundleURL.pathExtension == "app"
    }

    let settings: AppSettings
    let history: HistoryStore
    let store: MonitorStore

    init() {
        let settings = AppSettings()
        let history = HistoryStore()
        self.settings = settings
        self.history = history
        self.store = MonitorStore(settings: settings, history: history)
    }
}
