import Foundation
import IOKit
import IOKit.ps

public enum BatterySampler {
    public static func sample() -> BatterySnapshot {
        let hostName = ProcessInfo.processInfo.hostName
        let machineModel = readSysctlString("hw.model") ?? "Mac"
        let now = Date()

        guard let props = readSmartBatteryProperties() else {
            let adapter = PowerAdapterReader.read(from: nil)
            return BatterySnapshot(
                timestamp: now,
                hostName: hostName,
                machineModel: machineModel,
                hasBattery: false,
                battery: nil,
                adapter: adapter.isConnected ? adapter : nil,
                status: .unavailable,
                statusReason: "No internal battery detected on this Mac.",
                recommendations: ["BatteryPulse monitors internal MacBook batteries; desktop Macs without a battery have no cell telemetry."]
            )
        }

        let metrics = parseMetrics(from: props)
        let adapter = PowerAdapterReader.read(from: props)
        let summary = HealthEvaluator.summarize(metrics: metrics)
        let status = HealthEvaluator.status(for: metrics.healthGrade)

        return BatterySnapshot(
            timestamp: now,
            hostName: hostName,
            machineModel: machineModel,
            hasBattery: true,
            battery: metrics,
            adapter: adapter,
            status: status,
            statusReason: summary.reason,
            recommendations: summary.recommendations
        )
    }

    public static func parseMetrics(from props: [String: Any], powerSourcePercent: Int? = nil) -> BatteryMetrics {
        let rawCurrent = intValue(props["AppleRawCurrentCapacity"])
            ?? intValue(props["CurrentCapacity"])
            ?? 0
        let rawMax = intValue(props["AppleRawMaxCapacity"])
            ?? intValue(props["NominalChargeCapacity"])
            ?? intValue(props["MaxCapacity"])
            ?? 0
        let designCapacity = intValue(props["DesignCapacity"]) ?? max(rawMax, 1)

        let psPercent = powerSourcePercent ?? readPowerSourcePercentage()
        let chargePercent: Int
        if let psPercent = psPercent {
            chargePercent = max(0, min(100, psPercent))
        } else if let currentPct = intValue(props["CurrentCapacity"]),
                  let maxPct = intValue(props["MaxCapacity"]),
                  maxPct > 0, maxPct <= 100 {
            chargePercent = max(0, min(100, Int(round(Double(currentPct) / Double(maxPct) * 100.0))))
        } else if rawMax > 0 {
            chargePercent = max(0, min(100, Int(round(Double(rawCurrent) / Double(rawMax) * 100.0))))
        } else {
            chargePercent = 0
        }

        let healthPercent: Int
        if designCapacity > 0 && rawMax > 0 {
            healthPercent = max(0, min(100, Int(round(Double(rawMax) / Double(designCapacity) * 100.0))))
        } else {
            healthPercent = 100
        }
        let wearPercent = max(0, 100 - healthPercent)

        let cycleCount = intValue(props["CycleCount"]) ?? 0
        let designCycleCount = intValue(props["DesignCycleCount9C"])

        // AppleSmartBattery reports Temperature in decikelvin (e.g. 3015 = 301.5 K = 28.35 C)
        let rawTemp = intValue(props["Temperature"]) ?? 2981
        let temperatureCelsius = Double(rawTemp) / 10.0 - 273.15

        let voltageMv = intValue(props["Voltage"]) ?? 0
        let amperageMa = signedIntValue(props["InstantAmperage"])
            ?? signedIntValue(props["Amperage"])
            ?? 0
        let powerWatts = (Double(voltageMv) * Double(amperageMa)) / 1_000_000.0

        let isCharging = (props["IsCharging"] as? Bool) ?? false
        let externalConnected = (props["ExternalConnected"] as? Bool) ?? false
        let fullyCharged = (props["FullyCharged"] as? Bool) ?? false

        let rawTimeRemaining = intValue(props["TimeRemaining"])
            ?? (isCharging ? intValue(props["AvgTimeToFull"]) : intValue(props["AvgTimeToEmpty"]))
        let timeRemainingMinutes: Int?
        if let mins = rawTimeRemaining, mins > 0, mins < 65535 {
            timeRemainingMinutes = mins
        } else {
            timeRemainingMinutes = nil
        }

        let manufacturer = cleanString(props["Manufacturer"] as? String)
        let deviceName = cleanString(props["DeviceName"] as? String)
        let serialNumber = cleanString(props["Serial"] as? String)
        let permanentFailureStatus = intValue(props["PermanentFailureStatus"]) ?? 0

        let grade = HealthEvaluator.grade(
            healthPercent: healthPercent,
            temperatureCelsius: temperatureCelsius,
            permanentFailureStatus: permanentFailureStatus,
            cycleCount: cycleCount,
            designCycleCount: designCycleCount
        )

        return BatteryMetrics(
            chargePercent: chargePercent,
            rawCurrentCapacityMah: rawCurrent,
            rawMaxCapacityMah: rawMax,
            designCapacityMah: designCapacity,
            healthPercent: healthPercent,
            wearPercent: wearPercent,
            cycleCount: cycleCount,
            designCycleCount: designCycleCount,
            temperatureCelsius: temperatureCelsius,
            voltageMv: voltageMv,
            amperageMa: amperageMa,
            powerWatts: powerWatts,
            isCharging: isCharging,
            externalConnected: externalConnected,
            fullyCharged: fullyCharged,
            timeRemainingMinutes: timeRemainingMinutes,
            manufacturer: manufacturer,
            deviceName: deviceName,
            serialNumber: serialNumber,
            permanentFailureStatus: permanentFailureStatus,
            healthGrade: grade
        )
    }

    private static func readSmartBatteryProperties() -> [String: Any]? {
        let matching = IOServiceMatching("AppleSmartBattery")
        let service = IOServiceGetMatchingService(kIOMainPortDefault, matching)
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }

        var properties: Unmanaged<CFMutableDictionary>?
        let result = IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0)
        guard result == KERN_SUCCESS, let dict = properties?.takeRetainedValue() as? [String: Any] else {
            return nil
        }
        return dict
    }

    private static func readPowerSourcePercentage() -> Int? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else {
            return nil
        }

        for ps in list {
            guard let desc = IOPSGetPowerSourceDescription(info, ps)?.takeUnretainedValue() as? [String: Any],
                  (desc[kIOPSTypeKey] as? String) == kIOPSInternalBatteryType else {
                continue
            }
            if let current = desc[kIOPSCurrentCapacityKey] as? Int,
               let maxCap = desc[kIOPSMaxCapacityKey] as? Int,
               maxCap > 0 {
                return Int(round(Double(current) / Double(maxCap) * 100.0))
            }
        }
        return nil
    }

    private static func readSysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        return String(cString: buffer)
    }

    private static func intValue(_ any: Any?) -> Int? {
        if let n = any as? NSNumber {
            return n.intValue
        }
        return any as? Int
    }

    private static func signedIntValue(_ any: Any?) -> Int? {
        guard let n = any as? NSNumber else {
            return any as? Int
        }
        let raw = n.uint64Value
        return Int(Int64(bitPattern: raw))
    }

    private static func cleanString(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}
