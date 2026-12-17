import Foundation

struct BatterySample: Codable, Equatable, Identifiable {
    var id: Date { timestamp }
    let timestamp: Date
    let chargePercent: Int
    let healthPercent: Int
    let temperatureCelsius: Double
    let powerWatts: Double
    let isCharging: Bool
}
