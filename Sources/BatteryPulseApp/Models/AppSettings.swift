import Combine
import Foundation

final class AppSettings: ObservableObject {
    enum MenuBarDisplay: String, CaseIterable, Identifiable {
        case iconOnly
        case charge
        case wattage
        case temperature
        case chargeAndWatts

        var id: String { rawValue }

        var label: String {
            switch self {
            case .iconOnly: return "Icon only"
            case .charge: return "Charge %"
            case .wattage: return "Power (W)"
            case .temperature: return "Temperature"
            case .chargeAndWatts: return "Charge % + Power"
            }
        }
    }

    private let defaults = UserDefaults.standard

    @Published var refreshInterval: TimeInterval {
        didSet { defaults.set(refreshInterval, forKey: "refreshInterval") }
    }

    @Published var menuBarDisplay: MenuBarDisplay {
        didSet { defaults.set(menuBarDisplay.rawValue, forKey: "menuBarDisplay") }
    }

    @Published var useFahrenheit: Bool {
        didSet { defaults.set(useFahrenheit, forKey: "useFahrenheit") }
    }

    @Published var alertOnLowCharge: Bool {
        didSet { defaults.set(alertOnLowCharge, forKey: "alertOnLowCharge") }
    }

    @Published var lowChargeThreshold: Int {
        didSet { defaults.set(lowChargeThreshold, forKey: "lowChargeThreshold") }
    }

    @Published var alertOnHighTemp: Bool {
        didSet { defaults.set(alertOnHighTemp, forKey: "alertOnHighTemp") }
    }

    @Published var highTempThreshold: Double {
        didSet { defaults.set(highTempThreshold, forKey: "highTempThreshold") }
    }

    @Published var alertOnHealthDrop: Bool {
        didSet { defaults.set(alertOnHealthDrop, forKey: "alertOnHealthDrop") }
    }

    @Published var historyRetentionHours: Int {
        didSet { defaults.set(historyRetentionHours, forKey: "historyRetentionHours") }
    }

    init() {
        let interval = defaults.object(forKey: "refreshInterval") as? TimeInterval ?? 30
        self.refreshInterval = interval

        if let raw = defaults.string(forKey: "menuBarDisplay"),
           let mode = MenuBarDisplay(rawValue: raw) {
            self.menuBarDisplay = mode
        } else {
            self.menuBarDisplay = .charge
        }

        self.useFahrenheit = defaults.bool(forKey: "useFahrenheit")
        self.alertOnLowCharge = defaults.object(forKey: "alertOnLowCharge") as? Bool ?? true
        self.lowChargeThreshold = defaults.object(forKey: "lowChargeThreshold") as? Int ?? 15
        self.alertOnHighTemp = defaults.object(forKey: "alertOnHighTemp") as? Bool ?? true
        self.highTempThreshold = defaults.object(forKey: "highTempThreshold") as? Double ?? 45.0
        self.alertOnHealthDrop = defaults.object(forKey: "alertOnHealthDrop") as? Bool ?? true
        self.historyRetentionHours = defaults.object(forKey: "historyRetentionHours") as? Int ?? 24
    }
}
