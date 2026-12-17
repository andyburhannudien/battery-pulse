import SwiftUI

struct HistoryChartView: View {
    let samples: [BatterySample]
    let mode: ChartMode
    var height: CGFloat = 90

    enum ChartMode {
        case charge
        case temperature(useFahrenheit: Bool)
    }

    var body: some View {
        if samples.count < 2 {
            Text("Collecting history samples…")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, minHeight: height)
        } else {
            GeometryReader { geo in
                let values = samples.map { value(for: $0) }
                let bounds = range(for: values)
                let minVal = bounds.min
                let maxVal = bounds.max
                let span = max(0.01, maxVal - minVal)

                ZStack {
                    Path { path in
                        for (index, val) in values.enumerated() {
                            let x = geo.size.width * CGFloat(index) / CGFloat(max(1, values.count - 1))
                            let norm = (val - minVal) / span
                            let y = geo.size.height * (1 - CGFloat(norm))
                            if index == 0 {
                                path.move(to: CGPoint(x: x, y: y))
                            } else {
                                path.addLine(to: CGPoint(x: x, y: y))
                            }
                        }
                    }
                    .stroke(strokeColor, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
            }
            .frame(height: height)
        }
    }

    private var strokeColor: Color {
        switch mode {
        case .charge:
            return .green
        case .temperature:
            return .orange
        }
    }

    private func value(for sample: BatterySample) -> Double {
        switch mode {
        case .charge:
            return Double(sample.chargePercent)
        case .temperature(let useFahrenheit):
            return useFahrenheit ? (sample.temperatureCelsius * 9.0 / 5.0 + 32.0) : sample.temperatureCelsius
        }
    }

    private func range(for values: [Double]) -> (min: Double, max: Double) {
        switch mode {
        case .charge:
            return (0, 100)
        case .temperature:
            let lo = (values.min() ?? 20) - 2
            let hi = (values.max() ?? 40) + 2
            return (lo, hi)
        }
    }
}
