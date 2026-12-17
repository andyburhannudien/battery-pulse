import Foundation

public enum HealthEvaluator {
    public static func grade(
        healthPercent: Int,
        temperatureCelsius: Double,
        permanentFailureStatus: Int,
        cycleCount: Int,
        designCycleCount: Int?
    ) -> HealthGrade {
        if permanentFailureStatus != 0 || healthPercent < 60 || temperatureCelsius >= 50 {
            return .critical
        }
        if healthPercent < 75 || temperatureCelsius >= 45 {
            return .warning
        }
        if healthPercent < 85 || temperatureCelsius >= 40 {
            return .fair
        }
        if let designCycles = designCycleCount, designCycles > 0, cycleCount >= designCycles {
            return .fair
        }
        if healthPercent >= 95 && temperatureCelsius < 35 {
            return .excellent
        }
        return .good
    }

    public static func status(for grade: HealthGrade?) -> BatteryStatus {
        guard let grade = grade else { return .unavailable }
        switch grade {
        case .excellent: return .excellent
        case .good: return .good
        case .fair: return .fair
        case .warning: return .warning
        case .critical: return .critical
        }
    }

    public static func summarize(metrics: BatteryMetrics) -> (reason: String, recommendations: [String]) {
        var issues: [String] = []
        var recommendations: [String] = []

        if metrics.permanentFailureStatus != 0 {
            issues.append("Hardware battery fault reported (status \(metrics.permanentFailureStatus)).")
            recommendations.append("Back up your data and have the battery serviced by Apple or an authorized provider.")
        }

        if metrics.healthPercent < 60 {
            issues.append("Maximum capacity has degraded to \(metrics.healthPercent)% of design capacity.")
            recommendations.append("Battery replacement is recommended to restore runtime and prevent unexpected shutdowns.")
        } else if metrics.healthPercent < 80 {
            issues.append("Battery capacity is \(metrics.healthPercent)% of design (\(metrics.wearPercent)% wear).")
            recommendations.append("Consider enabling Optimized Battery Charging in System Settings to slow further chemical aging.")
        }

        if metrics.temperatureCelsius >= 45 {
            issues.append(String(format: "Battery temperature is elevated (%.1f°C).", metrics.temperatureCelsius))
            recommendations.append("Improve airflow, avoid heavy workloads while charging, and keep the Mac off soft surfaces.")
        } else if metrics.temperatureCelsius >= 40 {
            issues.append(String(format: "Battery is running warm (%.1f°C).", metrics.temperatureCelsius))
        }

        if let design = metrics.designCycleCount, design > 0, metrics.cycleCount >= design {
            issues.append("Cycle count (\(metrics.cycleCount)) has reached the rated \(design)-cycle design limit.")
            recommendations.append("Monitor runtime closely; cells past their rated cycle count degrade faster.")
        }

        if !metrics.externalConnected && metrics.chargePercent <= 15 {
            issues.append("Charge is low (\(metrics.chargePercent)%).")
            recommendations.append("Connect a power adapter soon to avoid deep discharge.")
        }

        if issues.isEmpty {
            let reason = "Battery health is \(metrics.healthPercent)% with \(metrics.cycleCount) cycles and normal thermal conditions."
            recommendations.append("No action needed. Battery is operating within normal parameters.")
            return (reason, recommendations)
        }

        return (issues.joined(separator: " "), recommendations)
    }
}
