import SwiftUI

struct GaugeView: View {
    let value: Int
    let label: String
    let color: Color
    var size: CGFloat = 84
    var lineWidth: CGFloat = 8

    private var progress: Double {
        Double(max(0, min(100, value))) / 100.0
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.08), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    color,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.35), value: progress)

            VStack(spacing: 1) {
                Text("\(value)%")
                    .font(.system(size: size * 0.24, weight: .bold, design: .rounded))
                    .monospacedDigit()

                Text(label.uppercased())
                    .font(.system(size: max(8, size * 0.1), weight: .semibold))
                    .foregroundColor(.secondary)
            }
        }
        .frame(width: size, height: size)
    }
}
