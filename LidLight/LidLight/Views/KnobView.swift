import SwiftUI

struct KnobView: View {
    let value: Double // 0–1
    let label: String
    let minLabel: String
    let maxLabel: String
    let displayValue: String

    private let size: CGFloat = 160
    private let sweepAngle: Double = 270
    private let startAngle: Double = 135 // degrees from top, clockwise

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                // Neumorphic outer circle
                Circle()
                    .fill(Color(white: 0.93))
                    .frame(width: size, height: size)
                    .shadow(color: Color.black.opacity(0.2), radius: 10, x: 6, y: 6)
                    .shadow(color: Color.white.opacity(0.9), radius: 10, x: -6, y: -6)

                // Inner knob
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(white: 0.96), Color(white: 0.88)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: size * 0.72, height: size * 0.72)
                    .shadow(color: Color.black.opacity(0.1), radius: 4, x: 2, y: 2)
                    .shadow(color: Color.white.opacity(0.7), radius: 4, x: -2, y: -2)

                // Tick marks
                Canvas { context, canvasSize in
                    let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                    let outerRadius = size / 2 - 4
                    let innerRadius = outerRadius - 10
                    let tickCount = 24

                    for i in 0...tickCount {
                        let fraction = Double(i) / Double(tickCount)
                        let angleDeg = startAngle + fraction * sweepAngle
                        let angleRad = angleDeg * .pi / 180

                        let outer = CGPoint(
                            x: center.x + outerRadius * CGFloat(cos(angleRad)),
                            y: center.y + outerRadius * CGFloat(sin(angleRad))
                        )
                        let inner = CGPoint(
                            x: center.x + innerRadius * CGFloat(cos(angleRad)),
                            y: center.y + innerRadius * CGFloat(sin(angleRad))
                        )

                        var path = Path()
                        path.move(to: outer)
                        path.addLine(to: inner)

                        let isActive = fraction <= value
                        context.stroke(
                            path,
                            with: .color(isActive ? Color.black.opacity(0.6) : Color.black.opacity(0.15)),
                            lineWidth: i % 6 == 0 ? 2 : 1
                        )
                    }
                }
                .frame(width: size, height: size)

                // Indicator dot on knob
                let indicatorAngle = startAngle + value * sweepAngle
                let indicatorRadius = size * 0.72 / 2 - 14
                Circle()
                    .fill(Color.black.opacity(0.7))
                    .frame(width: 8, height: 8)
                    .offset(
                        x: indicatorRadius * CGFloat(cos(indicatorAngle * .pi / 180)),
                        y: indicatorRadius * CGFloat(sin(indicatorAngle * .pi / 180))
                    )

                // MIN/MAX labels at arc endpoints
                let minAngleRad = (startAngle + sweepAngle + 15) * .pi / 180
                let maxAngleRad = (startAngle - 15) * .pi / 180
                let labelRadius = size / 2 + 14

                Text(minLabel)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(Color(white: 0.4))
                    .offset(
                        x: labelRadius * CGFloat(cos(minAngleRad)),
                        y: labelRadius * CGFloat(sin(minAngleRad))
                    )

                Text(maxLabel)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(Color(white: 0.4))
                    .offset(
                        x: labelRadius * CGFloat(cos(maxAngleRad)),
                        y: labelRadius * CGFloat(sin(maxAngleRad))
                    )
            }
            .frame(width: size + 40, height: size + 40)

            // Label and value
            Text(displayValue)
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .foregroundColor(Color(red: 0x69/255.0, green: 0x69/255.0, blue: 0x69/255.0))

            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(Color(red: 0x69/255.0, green: 0x69/255.0, blue: 0x69/255.0))
                .textCase(.uppercase)
                .tracking(1.2)
        }
        .animation(.easeOut(duration: 0.1), value: value)
    }
}
