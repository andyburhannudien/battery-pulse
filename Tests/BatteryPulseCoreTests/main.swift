import BatteryPulseCore
import Foundation

func assert(_ condition: @autoclosure () -> Bool, _ message: String) {
    if !condition() {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

// 1. Test HealthEvaluator grading
assert(
    HealthEvaluator.grade(healthPercent: 98, temperatureCelsius: 30.0, permanentFailureStatus: 0, cycleCount: 40, designCycleCount: 1000) == .excellent,
    "Expected .excellent for 98% health at 30C"
)
assert(
    HealthEvaluator.grade(healthPercent: 88, temperatureCelsius: 32.0, permanentFailureStatus: 0, cycleCount: 250, designCycleCount: 1000) == .good,
    "Expected .good for 88% health"
)
assert(
    HealthEvaluator.grade(healthPercent: 80, temperatureCelsius: 32.0, permanentFailureStatus: 0, cycleCount: 400, designCycleCount: 1000) == .fair,
    "Expected .fair for 80% health"
)
assert(
    HealthEvaluator.grade(healthPercent: 70, temperatureCelsius: 32.0, permanentFailureStatus: 0, cycleCount: 700, designCycleCount: 1000) == .warning,
    "Expected .warning for 70% health"
)
assert(
    HealthEvaluator.grade(healthPercent: 55, temperatureCelsius: 32.0, permanentFailureStatus: 0, cycleCount: 950, designCycleCount: 1000) == .critical,
    "Expected .critical for 55% health"
)
assert(
    HealthEvaluator.grade(healthPercent: 95, temperatureCelsius: 30.0, permanentFailureStatus: 1, cycleCount: 10, designCycleCount: 1000) == .critical,
    "Expected .critical when permanentFailureStatus != 0"
)

// 2. Test AppleSmartBattery dictionary parsing (including signed two's complement amperage)
let negativeAmperage = UInt64(bitPattern: Int64(-1250))
let mockProps: [String: Any] = [
    "AppleRawCurrentCapacity": 3800,
    "AppleRawMaxCapacity": 4500,
    "DesignCapacity": 5000,
    "CycleCount": 120,
    "DesignCycleCount9C": 1000,
    "Temperature": 3031, // 303.1 K = 29.95 C
    "Voltage": 12000,
    "InstantAmperage": NSNumber(value: negativeAmperage),
    "IsCharging": false,
    "ExternalConnected": false,
    "FullyCharged": false,
    "TimeRemaining": 185,
    "Manufacturer": "SMP",
    "DeviceName": "bq40z651",
    "PermanentFailureStatus": 0
]

let metrics = BatterySampler.parseMetrics(from: mockProps, powerSourcePercent: 84)
assert(metrics.chargePercent == 84, "Charge percent should be 84")
assert(metrics.healthPercent == 90, "Health percent should be 90 (4500/5000)")
assert(metrics.wearPercent == 10, "Wear percent should be 10")
assert(metrics.amperageMa == -1250, "Signed amperage should be -1250 mA, got \(metrics.amperageMa)")
assert(abs(metrics.powerWatts - (-15.0)) < 0.01, "Power should be -15.0 W, got \(metrics.powerWatts)")
assert(abs(metrics.temperatureCelsius - 29.95) < 0.1, "Temp should be ~29.95 C")
assert(metrics.healthGrade == .good, "Grade should be .good")

// 3. Test live sampler & JSON encoding
let liveSnapshot = BatterySampler.sample()
let encoder = JSONEncoder()
encoder.dateEncodingStrategy = .iso8601
let encoded = try encoder.encode(liveSnapshot)
assert(!encoded.isEmpty, "Encoded JSON should not be empty")

print("BatteryPulseSelfTest: all assertions passed.")
