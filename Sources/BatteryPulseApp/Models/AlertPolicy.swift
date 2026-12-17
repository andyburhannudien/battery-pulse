import BatteryPulseCore
import Foundation

struct AlertEvent: Equatable {
    let key: String
    let title: String
    let body: String
}

final class AlertPolicy {
    private var lastFired: [String: Date] = [:]
    private let cooldown: TimeInterval = 3600 // 1 hour per rule

    func evaluate(snapshot: BatterySnapshot, settings: AppSettings, now: Date = Date()) -> [AlertEvent] {
        guard snapshot.hasBattery, let b = snapshot.battery else { return [] }
        var events: [AlertEvent] = []

        if settings.alertOnLowCharge && !b.externalConnected && b.chargePercent <= settings.lowChargeThreshold {
            let key = "low_charge"
            if shouldFire(key: key, now: now) {
                events.append(AlertEvent(
                    key: key,
                    title: "Battery Low (\(b.chargePercent)%)",
                    body: "Connect your Mac to power to avoid unexpected shutdown."
                ))
            }
        }

        if settings.alertOnHighTemp && b.temperatureCelsius >= settings.highTempThreshold {
            let key = "high_temp"
            if shouldFire(key: key, now: now) {
                let temp = Formatters.temperature(b.temperatureCelsius, useFahrenheit: settings.useFahrenheit)
                events.append(AlertEvent(
                    key: key,
                    title: "High Battery Temperature (\(temp))",
                    body: "Battery temperature crossed your configured threshold."
                ))
            }
        }

        if settings.alertOnHealthDrop && (b.healthGrade == .warning || b.healthGrade == .critical) {
            let key = "health_\(b.healthGrade.rawValue)"
            if shouldFire(key: key, now: now) {
                events.append(AlertEvent(
                    key: key,
                    title: "Battery Health \(b.healthGrade.rawValue)",
                    body: "Maximum capacity is \(b.healthPercent)% after \(b.cycleCount) cycles."
                ))
            }
        }

        return events
    }

    private func shouldFire(key: String, now: Date) -> Bool {
        if let prev = lastFired[key], now.timeIntervalSince(prev) < cooldown {
            return false
        }
        lastFired[key] = now
        return true
    }
}
