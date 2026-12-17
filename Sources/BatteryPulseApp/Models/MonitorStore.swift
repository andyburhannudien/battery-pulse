import BatteryPulseCore
import Combine
import Foundation

@MainActor
final class MonitorStore: ObservableObject {
    @Published private(set) var snapshot: BatterySnapshot?
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var isScanning = false
    @Published private(set) var lastError: String?

    private let settings: AppSettings
    private let history: HistoryStore
    private let alertPolicy = AlertPolicy()
    private var timer: Timer?

    init(settings: AppSettings, history: HistoryStore) {
        self.settings = settings
        self.history = history
        refresh()
        restartTimer()
    }

    func refresh() {
        guard !isScanning else { return }
        isScanning = true
        lastError = nil

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let sampled = BatterySampler.sample()
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.snapshot = sampled
                self.lastUpdated = sampled.timestamp
                self.isScanning = false

                if sampled.hasBattery, let b = sampled.battery {
                    let point = BatterySample(
                        timestamp: sampled.timestamp,
                        chargePercent: b.chargePercent,
                        healthPercent: b.healthPercent,
                        temperatureCelsius: b.temperatureCelsius,
                        powerWatts: b.powerWatts,
                        isCharging: b.isCharging
                    )
                    self.history.append(point, retentionHours: self.settings.historyRetentionHours)
                }

                let events = self.alertPolicy.evaluate(snapshot: sampled, settings: self.settings)
                for event in events {
                    NotificationService.send(title: event.title, body: event.body)
                }
            }
        }
    }

    func restartTimer() {
        timer?.invalidate()
        timer = nil
        let interval = settings.refreshInterval
        guard interval > 0 else { return }
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }
}
