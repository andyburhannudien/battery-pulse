# BatteryPulse

**Battery health, power, cycle, and thermal monitoring for macOS.**

[![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-FA7343.svg?style=flat&logo=swift)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-macOS%2012%2B-000000.svg?style=flat&logo=apple)](https://www.apple.com/macos/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

BatteryPulse reads the battery, power adapter, and thermal telemetry that macOS already exposes through IOKit (`AppleSmartBattery` and `IOPowerSources`), without kernel extensions, root privileges, or third-party services. It ships as a native menu bar application, a scriptable command-line tool, and a reusable Swift library.

---

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [Configuration](#configuration)
- [Notifications](#notifications)
- [How It Works](#how-it-works)
- [Health Grading](#health-grading)
- [JSON Output](#json-output)
- [Development](#development)
- [Troubleshooting](#troubleshooting)
- [Limitations](#limitations)
- [Roadmap](#roadmap)
- [Contributing](#contributing)
- [License](#license)

---

## Overview

| Surface | Description |
|---|---|
| **BatteryPulse.app** | Menu bar application with a popover summary and a full dashboard window. |
| **`batterypulse`** | ANSI terminal dashboard and JSON output for scripting. Bundled inside the app. |
| **BatteryPulseCore** | Foundation and IOKit library for sampling battery health, power, cycles, and adapter details. |

### What it reports

- Charge percentage, current capacity, full charge capacity, and design capacity (mAh)
- Battery health percentage, wear percentage, and health grade (`EXCELLENT`, `GOOD`, `FAIR`, `WARNING`, `CRITICAL`)
- Cycle count and rated design cycle limit (`DesignCycleCount9C`)
- Real-time wattage (W), voltage (mV), signed amperage (mA), and estimated time remaining / to full
- Internal battery temperature in Celsius and Fahrenheit
- External power adapter wattage, voltage, current, and identifier
- Graceful handling on desktop Macs without an internal battery

### Data source and safety

BatteryPulse runs entirely in user space:

- IOKit `AppleSmartBattery` — raw capacity, design capacity, cycle count, temperature, voltage, signed amperage, and hardware identity
- IOKit `IOPowerSources` — charge percentage and external power adapter details
- `sysctl` (`hw.model`) — Mac hardware model identifier

There are no kernel extensions, no privileged helpers, no background network requests, and no telemetry. The only outbound action is opening the GitHub repository in your browser when you click the GitHub icon.

---

## Features

### Menu bar application

- Configurable menu bar label: icon only, charge %, power (W), temperature, or charge % + power.
- Automatic warning icon when battery health reaches `WARNING` or `CRITICAL`.
- Popover dashboard (`360×480`) with charge and health gauges, power, temperature, cycles, time remaining, capacity, wear, and a 24-hour charge history chart.
- Full dashboard window (`min 900×600`) with a sidebar for **Overview**, **Health & Cycles**, **Power & Thermal**, and **Charger & Adapter**.
- Diagnostic summary with actionable recommendations.
- Raw snapshot JSON with copy and export actions.
- Clickable GitHub link with a repository tooltip in the popover, dashboard header, and settings.
- Native notifications with per-rule cooldowns.
- Launch at login via a user LaunchAgent.
- Charge and temperature history persisted across launches.
- No Dock icon (`LSUIElement`), no menu bar clutter beyond a single item.

### Command-line interface

- Visual ANSI dashboard with charge and health bars, capacity, cycles, thermal status, power draw, adapter info, and recommendations.
- Structured JSON output (`--json`) suitable for scripts and monitoring exporters.
- Continuous refresh (`--watch [seconds]`) with a configurable interval.
- Same sampling engine as the app.

---

## Requirements

- **macOS 12.0 Monterey or later**
- **Swift 5.9+** with Xcode Command Line Tools (`xcode-select --install`)
- No third-party Swift packages

The app intentionally avoids macOS 13+ APIs so that it remains compatible with Monterey; the deployment target is macOS 12.

---

## Installation

### From a release DMG

Download the artifact that matches your Mac:

| Architecture | File |
|---|---|
| Apple Silicon | `BatteryPulse-<version>-macos-arm64.dmg` |
| Intel | `BatteryPulse-<version>-macos-x86_64.dmg` |
| Universal | `BatteryPulse-<version>-macos-universal.dmg` |

Verify the download, open the image, and drag BatteryPulse to Applications:

```bash
shasum -a 256 -c BatteryPulse-<version>-macos-<arch>.dmg.sha256
open BatteryPulse-<version>-macos-<arch>.dmg
```

The disk image contains `BatteryPulse.app` and an `Applications` shortcut. The CLI is bundled at `BatteryPulse.app/Contents/Resources/batterypulse`.

### Build from source

```bash
git clone https://github.com/andyburhannudien/battery-pulse.git
cd battery-pulse

# Build dist/BatteryPulse.app (release configuration, ad-hoc signed)
make app

# Launch it
make run
```

`make app` produces a self-contained bundle:

```text
dist/BatteryPulse.app/
└── Contents/
    ├── Info.plist
    ├── MacOS/BatteryPulseApp
    └── Resources/
        ├── AppIcon.icns
        └── batterypulse       # bundled CLI
```

To produce a distributable disk image from the local build:

```bash
make dmg
```

### Install from a local build

Build first, then install:

```bash
make app
sudo make install
```

This installs:

- `/Applications/BatteryPulse.app`
- `/usr/local/bin/batterypulse`

`make install` uses the already-built `dist/BatteryPulse.app` and its bundled CLI; it does not rebuild the project as root. You can also copy the app manually:

```bash
ditto dist/BatteryPulse.app /Applications/BatteryPulse.app
open /Applications/BatteryPulse.app
```

Move the app to `/Applications` before enabling **Launch at login**; the login item stores the executable path inside the bundle.

### Uninstall

1. Open **Settings** and disable **Launch at login**, then quit BatteryPulse from the menu bar.
2. Remove the application, CLI, LaunchAgent, history, and preferences:

   ```bash
   make uninstall
   ```

   Or remove each item manually:

   ```bash
   launchctl bootout "gui/$(id -u)/dev.batterypulse.app" 2>/dev/null || true
   rm -rf /Applications/BatteryPulse.app
   rm -f /usr/local/bin/batterypulse
   rm -f "$HOME/Library/LaunchAgents/dev.batterypulse.app.plist"
   rm -rf "$HOME/Library/Application Support/BatteryPulse"
   defaults delete dev.batterypulse.app
   ```

### Code signing

Local builds are ad-hoc signed, which is sufficient for local development and normally allows notifications to work:

```bash
make app
```

To sign with a Developer ID certificate:

```bash
CODESIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" make app
```

The build script enables the hardened runtime and a secure timestamp when a non-ad-hoc identity is provided. Notarization is not automated yet; distributed builds may trigger Gatekeeper on other Macs until they are notarized.

### Regenerating the icon

```bash
make icon
```

`scripts/make-icon.swift` renders the icon with AppKit and converts the iconset with `iconutil`. The generated `Resources/AppIcon.icns` is committed, so this step is only needed when changing the artwork.

---

## Usage

### Menu bar application

- **Click** the battery icon in the menu bar to open the popover.
- Use the **Dashboard** button in the popover footer to open the full window, or click the gear icon for **Settings**.
- Use the GitHub icon in the popover, dashboard header, or settings to open this repository.

### Command-line interface

```text
Usage:
  batterypulse              Display battery dashboard in terminal
  batterypulse --json       Output structured JSON snapshot
  batterypulse --watch [s]  Refresh every N seconds (default: 5)
  batterypulse --help       Show this help message
```

Example terminal output:

```text
BatteryPulse · MacBookPro16,1 (MacBook-Pro.local)   WARNING 
────────────────────────────────────────────────────────────────
Charge    ██████████████████████████  100%  (Fully Charged)
Health    ██████████████████░░░░░░░░  68%  (32% wear)

Capacity  5716 / 5716 mAh  (Design: 8422 mAh)
Cycles    321 / 1000 rated
Temp      20.0°C (67.9°F)
Power     +0.01 W  (8391 mV, 1 mA)
Time      —
Adapter   60W USB-C / MagSafe Adapter · 60W

Battery capacity is 68% of design (32% wear).
  • Consider enabling Optimized Battery Charging in System Settings to slow further chemical aging.
```

The CLI is also available inside the app bundle:

```bash
/Applications/BatteryPulse.app/Contents/Resources/batterypulse --json
```

---

## Configuration

Settings are stored in the standard UserDefaults domain `dev.batterypulse.app`. In-app changes take effect immediately; external `defaults write` changes require relaunching the app.

| Key | Default | Description |
|---|---|---|
| `refreshInterval` | `30` | Automatic sampling interval in seconds. Supported values: `15`, `30`, `60`, `300`, and `0` (manual). |
| `menuBarDisplay` | `charge` | `iconOnly`, `charge`, `wattage`, `temperature`, or `chargeAndWatts`. |
| `useFahrenheit` | `false` | Display temperatures in Fahrenheit (`°F`) instead of Celsius (`°C`). |
| `alertOnLowCharge` | `true` | Notify when discharging below `lowChargeThreshold`. |
| `lowChargeThreshold` | `15` | Low-battery alert threshold (%). |
| `alertOnHighTemp` | `true` | Notify when battery temperature reaches `highTempThreshold`. |
| `highTempThreshold` | `45.0` | High-temperature alert threshold in Celsius. |
| `alertOnHealthDrop` | `true` | Notify when health grade reaches `WARNING` or `CRITICAL`. |
| `historyRetentionHours` | `24` | Hours of charge and temperature samples kept on disk (`12`, `24`, or `168`). |

---

## Notifications

Notifications require running from `BatteryPulse.app` (unbundled execution disables them safely). Authorization is requested at launch when bundled.

| Alert | Trigger | Cooldown |
|---|---|---|
| Low charge | Discharging and `chargePercent <= lowChargeThreshold` (default 15%) | 1 hour |
| High temperature | `temperatureCelsius >= highTempThreshold` (default 45°C) | 1 hour |
| Health warning | Health grade reaches `WARNING` or `CRITICAL` | 1 hour |

---

## How It Works

### Sampling pipeline

1. `BatterySampler.sample()` queries IOKit for `AppleSmartBattery` properties via `IOServiceGetMatchingService`.
2. Capacity, cycle count, temperature (decikelvin → °C), voltage (mV), and signed 64-bit two's-complement amperage (mA) are parsed into `BatteryMetrics`.
3. `IOPSCopyPowerSourcesInfo()` provides the OS-reported charge percentage, and `PowerAdapterReader` reads `IOPSCopyExternalPowerAdapterDetails()` plus `AdapterDetails` for charger wattage and negotiation info.
4. `HealthEvaluator` derives `HealthGrade`, `BatteryStatus`, a diagnostic summary, and actionable recommendations.
5. Sampling runs on a background queue; published state and persisted history (`~/Library/Application Support/BatteryPulse/history.json`) are updated on the main actor.

### Architecture

```text
┌─────────────────────────────────────────────────────┐
│ BatteryPulseApp (macOS 12+)                         │
│ AppKit lifecycle + SwiftUI                          │
│ NSStatusItem · NSPopover · NSWindow                 │
└───────────────────────┬─────────────────────────────┘
                        │
                 BatteryPulseCore
        ┌───────────────┴────────────────┐
        │ BatterySampler                 │
        │ PowerAdapterReader             │
        │ HealthEvaluator                │
        └───────────────┬────────────────┘
                        │ IOKit (User Space)
                        ▼
      AppleSmartBattery & IOPowerSources
```

`BatteryPulseCLI` links the same `BatteryPulseCore` library and renders either an ANSI dashboard or JSON.

### Project layout

```text
Package.swift
Sources/
├── BatteryPulseCore/       # IOKit sampler, adapter reader, health evaluator, models
├── BatteryPulseCLI/        # Terminal UI and argument handling
└── BatteryPulseApp/
    ├── main.swift          # NSApplication entry point
    ├── App/                # AppDelegate and environment wiring
    ├── Models/             # Settings, monitor store, alert policy, history
    ├── Services/           # Notifications, login item, JSON exporting
    ├── Views/              # Popover, dashboard, detail views, settings, components
    └── Utilities/          # Formatting and palette helpers
Tests/
└── BatteryPulseCoreTests/  # Dependency-free self-test harness
Resources/
├── Info.plist
└── AppIcon.icns
scripts/
├── build-app.sh
├── make-dmg.sh
└── make-icon.swift
```

### macOS 12 compatibility

The app deliberately avoids newer APIs:

| Avoided (macOS 13+) | Replacement |
|---|---|
| `MenuBarExtra` | `NSStatusItem` + `NSPopover` |
| `Window` / `Settings` scenes | `NSWindow` + `NSHostingController` |
| `NavigationSplitView` | `HSplitView` + custom sidebar |
| Swift Charts | Custom `Path` line chart |
| `SMAppService` | User LaunchAgent |
| `@Observable` | `ObservableObject` + `@Published` |

---

## Health Grading

Grades are evaluated top to bottom; the first matching condition wins.

| Grade | Condition |
|---|---|
| **CRITICAL** | `permanentFailureStatus != 0`, health `< 60%`, or temperature `>= 50°C` |
| **WARNING** | Health `< 75%`, or temperature `>= 45°C` |
| **FAIR** | Health `< 85%`, temperature `>= 40°C`, or cycle count `>= designCycleCount` |
| **GOOD** | Default healthy operating range |
| **EXCELLENT** | Health `>= 95%` and temperature `< 35°C` |

---

## JSON Output

`batterypulse --json` emits a single JSON object representing `BatterySnapshot`:

```json
{
  "adapter": {
    "isConnected": true,
    "name": "60W USB-C / MagSafe Adapter",
    "watts": 60
  },
  "battery": {
    "amperageMa": 1,
    "chargePercent": 100,
    "cycleCount": 321,
    "designCapacityMah": 8422,
    "designCycleCount": 1000,
    "externalConnected": true,
    "fullyCharged": true,
    "healthGrade": "WARNING",
    "healthPercent": 68,
    "isCharging": false,
    "permanentFailureStatus": 0,
    "powerWatts": 0.008391,
    "rawCurrentCapacityMah": 5716,
    "rawMaxCapacityMah": 5716,
    "temperatureCelsius": 20.0,
    "voltageMv": 8391,
    "wearPercent": 32
  },
  "hasBattery": true,
  "hostName": "MacBook-Pro.local",
  "machineModel": "MacBookPro16,1",
  "recommendations": [
    "Consider enabling Optimized Battery Charging in System Settings to slow further chemical aging."
  ],
  "status": "WARNING",
  "statusReason": "Battery capacity is 68% of design (32% wear).",
  "timestamp": "2026-12-17T06:33:00Z"
}
```

---

## Development

```bash
# Build all targets
make build

# Run the self-test suite (BatteryPulseSelfTest)
make test

# Build release CLI only
make cli

# Build dist/BatteryPulse.app
make app

# Build release DMG and SHA-256 checksum
make dmg

# Clean build artifacts
make clean
```

---

## Troubleshooting

- **No battery detected on a MacBook**: Ensure `ioreg -rn AppleSmartBattery` returns data in Terminal. On desktop Macs (Mac mini, Mac Studio, iMac, Mac Pro), `hasBattery` is `false` and the app shows `UNAVAILABLE`.
- **Notifications do not appear**: Notifications require running from the bundled `BatteryPulse.app` (not `swift run BatteryPulseApp`). Check **System Settings → Notifications → BatteryPulse**.
- **Launch at login fails**: Move `BatteryPulse.app` to `/Applications` before toggling **Launch at login** in Settings.

---

## Limitations

- Battery health percentage is computed from `AppleRawMaxCapacity / DesignCapacity` as reported by the battery management controller, which can fluctuate slightly across calibration cycles.
- Desktop Macs without an internal battery do not expose cell telemetry.
- Optimized Battery Charging hold state is surfaced as `AC Connected (Hold)` when `ExternalConnected == true`, `IsCharging == false`, and `FullyCharged == false`.

---

## Roadmap

- Per-cell voltage delta view (when exposed by `BatteryData`)
- Automated GitHub Actions workflow for universal DMG releases and checksums
- Homebrew Cask formula alongside `core-pulse` and `disk-pulse`

---

## Contributing

Contributions are welcome. Please keep changes compatible with **macOS 12.0+** and **zero third-party dependencies**, and run `make test` and `make app` before opening a pull request.

---

## License

MIT License. See [LICENSE](LICENSE).
