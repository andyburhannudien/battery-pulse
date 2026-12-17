import Foundation

public enum HealthGrade: String, Codable, Equatable, Sendable, CaseIterable {
    case excellent = "EXCELLENT"
    case good = "GOOD"
    case fair = "FAIR"
    case warning = "WARNING"
    case critical = "CRITICAL"
}

public enum BatteryStatus: String, Codable, Equatable, Sendable {
    case excellent = "EXCELLENT"
    case good = "GOOD"
    case fair = "FAIR"
    case warning = "WARNING"
    case critical = "CRITICAL"
    case unavailable = "UNAVAILABLE"
}

public struct PowerAdapterInfo: Codable, Equatable, Sendable {
    public let isConnected: Bool
    public let name: String?
    public let watts: Int?
    public let voltageMv: Int?
    public let currentMa: Int?
    public let adapterID: Int?
    public let familyCode: Int?

    public init(
        isConnected: Bool,
        name: String? = nil,
        watts: Int? = nil,
        voltageMv: Int? = nil,
        currentMa: Int? = nil,
        adapterID: Int? = nil,
        familyCode: Int? = nil
    ) {
        self.isConnected = isConnected
        self.name = name
        self.watts = watts
        self.voltageMv = voltageMv
        self.currentMa = currentMa
        self.adapterID = adapterID
        self.familyCode = familyCode
    }
}

public struct BatteryMetrics: Codable, Equatable, Sendable {
    public let chargePercent: Int
    public let rawCurrentCapacityMah: Int
    public let rawMaxCapacityMah: Int
    public let designCapacityMah: Int
    public let healthPercent: Int
    public let wearPercent: Int
    public let cycleCount: Int
    public let designCycleCount: Int?
    public let temperatureCelsius: Double
    public let voltageMv: Int
    public let amperageMa: Int
    public let powerWatts: Double
    public let isCharging: Bool
    public let externalConnected: Bool
    public let fullyCharged: Bool
    public let timeRemainingMinutes: Int?
    public let manufacturer: String?
    public let deviceName: String?
    public let serialNumber: String?
    public let permanentFailureStatus: Int
    public let healthGrade: HealthGrade

    public var temperatureFahrenheit: Double {
        temperatureCelsius * 9.0 / 5.0 + 32.0
    }

    public var powerStateLabel: String {
        if !externalConnected {
            return "Discharging"
        }
        if fullyCharged {
            return "Fully Charged"
        }
        if isCharging {
            return "Charging"
        }
        return "AC Connected (Hold)"
    }

    public init(
        chargePercent: Int,
        rawCurrentCapacityMah: Int,
        rawMaxCapacityMah: Int,
        designCapacityMah: Int,
        healthPercent: Int,
        wearPercent: Int,
        cycleCount: Int,
        designCycleCount: Int?,
        temperatureCelsius: Double,
        voltageMv: Int,
        amperageMa: Int,
        powerWatts: Double,
        isCharging: Bool,
        externalConnected: Bool,
        fullyCharged: Bool,
        timeRemainingMinutes: Int?,
        manufacturer: String?,
        deviceName: String?,
        serialNumber: String?,
        permanentFailureStatus: Int,
        healthGrade: HealthGrade
    ) {
        self.chargePercent = chargePercent
        self.rawCurrentCapacityMah = rawCurrentCapacityMah
        self.rawMaxCapacityMah = rawMaxCapacityMah
        self.designCapacityMah = designCapacityMah
        self.healthPercent = healthPercent
        self.wearPercent = wearPercent
        self.cycleCount = cycleCount
        self.designCycleCount = designCycleCount
        self.temperatureCelsius = temperatureCelsius
        self.voltageMv = voltageMv
        self.amperageMa = amperageMa
        self.powerWatts = powerWatts
        self.isCharging = isCharging
        self.externalConnected = externalConnected
        self.fullyCharged = fullyCharged
        self.timeRemainingMinutes = timeRemainingMinutes
        self.manufacturer = manufacturer
        self.deviceName = deviceName
        self.serialNumber = serialNumber
        self.permanentFailureStatus = permanentFailureStatus
        self.healthGrade = healthGrade
    }
}

public struct BatterySnapshot: Codable, Equatable, Sendable {
    public let timestamp: Date
    public let hostName: String
    public let machineModel: String
    public let hasBattery: Bool
    public let battery: BatteryMetrics?
    public let adapter: PowerAdapterInfo?
    public let status: BatteryStatus
    public let statusReason: String
    public let recommendations: [String]

    public init(
        timestamp: Date,
        hostName: String,
        machineModel: String,
        hasBattery: Bool,
        battery: BatteryMetrics?,
        adapter: PowerAdapterInfo?,
        status: BatteryStatus,
        statusReason: String,
        recommendations: [String]
    ) {
        self.timestamp = timestamp
        self.hostName = hostName
        self.machineModel = machineModel
        self.hasBattery = hasBattery
        self.battery = battery
        self.adapter = adapter
        self.status = status
        self.statusReason = statusReason
        self.recommendations = recommendations
    }
}
