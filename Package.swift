// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BatteryPulse",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .executable(name: "batterypulse", targets: ["BatteryPulseCLI"]),
        .executable(name: "BatteryPulseApp", targets: ["BatteryPulseApp"]),
        .library(name: "BatteryPulseCore", targets: ["BatteryPulseCore"])
    ],
    targets: [
        .target(
            name: "BatteryPulseCore",
            dependencies: []
        ),
        .executableTarget(
            name: "BatteryPulseCLI",
            dependencies: ["BatteryPulseCore"]
        ),
        .executableTarget(
            name: "BatteryPulseApp",
            dependencies: ["BatteryPulseCore"]
        ),
        .executableTarget(
            name: "BatteryPulseSelfTest",
            dependencies: ["BatteryPulseCore"],
            path: "Tests/BatteryPulseCoreTests"
        )
    ]
)
