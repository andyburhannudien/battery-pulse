import AppKit
import BatteryPulseCore
import Combine
import SwiftUI

extension Notification.Name {
    static let batteryPulseShowSettings = Notification.Name("batteryPulseShowSettings")
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var dashboardWindow: NSWindow?
    private var settingsWindow: NSWindow?
    private var cancellables = Set<AnyCancellable>()

    let environment = AppEnvironment()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NotificationService.requestPermissionIfBundled()
        setupStatusItem()
        setupPopover()
        observeStore()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(showSettings),
            name: .batteryPulseShowSettings,
            object: nil
        )
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.imagePosition = .imageLeading
            button.action = #selector(togglePopover(_:))
            button.target = self
        }
        updateStatusItem()
    }

    private func setupPopover() {
        popover = NSPopover()
        popover.contentSize = NSSize(width: 360, height: 480)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(
            rootView: PopoverView(
                openDashboard: { [weak self] in self?.showDashboard() },
                openSettings: { [weak self] in self?.showSettings() },
                quit: { NSApp.terminate(nil) }
            )
            .environmentObject(environment)
            .environmentObject(environment.settings)
            .environmentObject(environment.history)
            .environmentObject(environment.store)
        )
    }

    private func observeStore() {
        environment.store.$snapshot
            .combineLatest(environment.settings.$menuBarDisplay, environment.settings.$useFahrenheit)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _, _, _ in
                self?.updateStatusItem()
            }
            .store(in: &cancellables)
    }

    private func updateStatusItem() {
        guard let button = statusItem.button else { return }
        let snapshot = environment.store.snapshot

        let symbolName: String
        if let b = snapshot?.battery {
            if b.healthGrade == .warning || b.healthGrade == .critical {
                symbolName = "exclamationmark.triangle.fill"
            } else if b.isCharging {
                symbolName = "battery.100.bolt"
            } else if b.chargePercent >= 85 {
                symbolName = "battery.100"
            } else if b.chargePercent >= 60 {
                symbolName = "battery.75"
            } else if b.chargePercent >= 35 {
                symbolName = "battery.50"
            } else if b.chargePercent >= 15 {
                symbolName = "battery.25"
            } else {
                symbolName = "battery.0"
            }
        } else {
            symbolName = "battery.100.bolt"
        }

        let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .medium)
        button.image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "BatteryPulse")?
            .withSymbolConfiguration(config)

        guard let b = snapshot?.battery else {
            button.title = ""
            return
        }

        switch environment.settings.menuBarDisplay {
        case .iconOnly:
            button.title = ""
        case .charge:
            button.title = " \(b.chargePercent)%"
        case .wattage:
            button.title = " " + Formatters.watts(b.powerWatts)
        case .temperature:
            button.title = " " + Formatters.temperature(b.temperatureCelsius, useFahrenheit: environment.settings.useFahrenheit)
        case .chargeAndWatts:
            button.title = " \(b.chargePercent)% · " + Formatters.watts(b.powerWatts)
        }
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    @objc func showDashboard() {
        popover.performClose(nil)
        if dashboardWindow == nil {
            let view = DashboardView()
                .environmentObject(environment)
                .environmentObject(environment.settings)
                .environmentObject(environment.history)
                .environmentObject(environment.store)

            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 960, height: 640),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.title = "BatteryPulse"
            window.minSize = NSSize(width: 900, height: 600)
            window.center()
            window.isReleasedWhenClosed = false
            window.contentViewController = NSHostingController(rootView: view)
            dashboardWindow = window
        }
        dashboardWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func showSettings() {
        popover.performClose(nil)
        if settingsWindow == nil {
            let view = SettingsView()
                .environmentObject(environment)
                .environmentObject(environment.settings)
                .environmentObject(environment.history)
                .environmentObject(environment.store)

            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 460, height: 620),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window.title = "BatteryPulse Settings"
            window.center()
            window.isReleasedWhenClosed = false
            window.contentViewController = NSHostingController(rootView: view)
            settingsWindow = window
        }
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
