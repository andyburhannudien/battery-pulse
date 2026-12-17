import Foundation
import IOKit.ps

public enum PowerAdapterReader {
    public static func read(from smartBatteryProps: [String: Any]? = nil) -> PowerAdapterInfo {
        let externalConnected = (smartBatteryProps?["ExternalConnected"] as? Bool) ?? false

        if let details = IOPSCopyExternalPowerAdapterDetails()?.takeRetainedValue() as? [String: Any] {
            let watts = intValue(details[kIOPSPowerAdapterWattsKey])
            let current = intValue(details[kIOPSPowerAdapterCurrentKey])
            let adapterID = intValue(details[kIOPSPowerAdapterIDKey])
            let familyCode = intValue(details[kIOPSPowerAdapterFamilyKey])
            let name = (details["Name"] as? String) ?? defaultName(forWatts: watts)

            let adapterDetails = smartBatteryProps?["AdapterDetails"] as? [String: Any]
            let voltageMv = intValue(adapterDetails?["AdapterVoltage"])

            return PowerAdapterInfo(
                isConnected: true,
                name: name,
                watts: watts,
                voltageMv: voltageMv,
                currentMa: current,
                adapterID: adapterID,
                familyCode: familyCode
            )
        }

        if let adapterDetails = smartBatteryProps?["AdapterDetails"] as? [String: Any], externalConnected {
            let watts = intValue(adapterDetails["Watts"])
            let voltageMv = intValue(adapterDetails["AdapterVoltage"])
            let currentMa = intValue(adapterDetails["Current"])
            let adapterID = intValue(adapterDetails["AdapterID"])
            let familyCode = intValue(adapterDetails["FamilyCode"])
            let name = (adapterDetails["Name"] as? String) ?? defaultName(forWatts: watts)

            return PowerAdapterInfo(
                isConnected: true,
                name: name,
                watts: watts,
                voltageMv: voltageMv,
                currentMa: currentMa,
                adapterID: adapterID,
                familyCode: familyCode
            )
        }

        return PowerAdapterInfo(isConnected: externalConnected)
    }

    private static func defaultName(forWatts watts: Int?) -> String? {
        guard let watts = watts, watts > 0 else { return nil }
        return "\(watts)W USB-C / MagSafe Adapter"
    }

    private static func intValue(_ any: Any?) -> Int? {
        if let n = any as? NSNumber {
            return n.intValue
        }
        return any as? Int
    }
}
