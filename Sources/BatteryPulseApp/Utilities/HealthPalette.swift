import BatteryPulseCore
import SwiftUI

enum HealthPalette {
    static func color(for status: BatteryStatus) -> Color {
        switch status {
        case .excellent, .good:
            return .green
        case .fair:
            return .yellow
        case .warning:
            return .orange
        case .critical:
            return .red
        case .unavailable:
            return .gray
        }
    }

    static func color(for grade: HealthGrade) -> Color {
        switch grade {
        case .excellent, .good:
            return .green
        case .fair:
            return .yellow
        case .warning:
            return .orange
        case .critical:
            return .red
        }
    }

    static func color(forCharge percentage: Int, isCharging: Bool) -> Color {
        if isCharging {
            return .green
        }
        if percentage <= 15 {
            return .red
        } else if percentage <= 30 {
            return .yellow
        }
        return .green
    }

    static func color(forHealth percentage: Int) -> Color {
        if percentage >= 85 {
            return .green
        } else if percentage >= 75 {
            return .yellow
        } else if percentage >= 60 {
            return .orange
        } else {
            return .red
        }
    }

    static func color(forTemperature celsius: Double) -> Color {
        if celsius < 40 {
            return .green
        } else if celsius < 45 {
            return .yellow
        } else {
            return .red
        }
    }
}
