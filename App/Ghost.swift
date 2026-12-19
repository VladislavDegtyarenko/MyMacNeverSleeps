import SwiftUI

struct Ghost: View {
    let wake: Double
    let time: Double
    let isPaused: Bool

    private let INK = Color(red: 0.13, green: 0.08, blue: 0.26)
    private let BLUSH = Color(red: 1, green: 0.58, blue: 0.78)

    var body: some View {
        let breath = sin(time * 1.8) * (1 - wake)
        let blink = pow(max(0, cos(time * 1.45)), 160)
        let openness = isPaused ? 0 : wake * (1 - blink)

        ZStack {
            Sheet(wave: sin(time * 3) * wake)
                .fill(RadialGradient(colors: [.white, Color(red: 0.92, green: 0.91, blue: 1),
                                               Color(red: 0.78, green: 0.74, blue: 0.96)],
                                     center: UnitPoint(x: 0.36, y: 0.3), startRadius: 2, endRadius: 66)
                    .shadow(.inner(color: .white.opacity(0.95), radius: 3, y: 2))
                    .shadow(.inner(color: .cyan.opacity(0.78 * wake), radius: 4, x: 2, y: -2))
                    .shadow(.inner(color: .pink.opacity(0.24), radius: 3, x: -3)))

            Sheet(wave: sin(time * 3) * wake)
                .stroke(.white.opacity(0.84), lineWidth: 0.9)

            Ellipse()
                .fill(.white.opacity(0.92))
                .frame(width: 20, height: 8)
                .blur(radius: 1.4)
                .rotationEffect(.degrees(-34))
                .offset(x: -16, y: -24)

            ForEach([-1, 1], id: \.self) { side in
                let direction = Double(side)
                Circle()
                    .fill(LinearGradient(colors: [.white, BLUSH], startPoint: .topLeading, endPoint: .bottom))
                    .frame(width: 12)
                    .blur(radius: 0.6)
                    .offset(x: 25 * direction, y: 8 - 6 * wake)

                ZStack {
                    Path { path in
                        path.move(to: CGPoint(x: 1, y: 6))
                        path.addCurve(to: CGPoint(x: 15, y: 6), control1: CGPoint(x: 3, y: 14),
                                      control2: CGPoint(x: 13, y: 14))
                    }
                    .stroke(INK, style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
                    .frame(width: 16, height: 16)
                    .opacity(1 - openness)

                    Capsule()
                        .fill(LinearGradient(colors: [INK, .indigo], startPoint: .center, endPoint: .bottom))
                        .frame(width: 11, height: 15)
                        .overlay(Circle().fill(.white).frame(width: 4).offset(x: -1.6, y: -3))
                        .scaleEffect(x: 1, y: max(0.06, openness))
                        .opacity(openness)
                }
                .offset(x: 15 * direction, y: -1 - 8 * wake)
            }

            if isPaused {
                Capsule()
                    .fill(INK)
                    .frame(width: 10, height: 3)
                    .offset(y: 5)
            } else {
                UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 7,
                                       bottomTrailingRadius: 7, topTrailingRadius: 2)
                    .fill(INK)
                    .frame(width: 14, height: 11)
                    .overlay(Ellipse().fill(.pink.gradient).frame(width: 10, height: 6).offset(y: 2))
                    .scaleEffect(wake)
                    .opacity(wake)
                    .offset(y: 3)
            }
        }
        .frame(width: 90, height: 84)
        .scaleEffect(x: 1 - breath * 0.018, y: 1 + breath * 0.042, anchor: .bottom)
    }
}

private struct Sheet: Shape {
    let wave: Double

    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: 45, y: 1))
            path.addCurve(to: CGPoint(x: 4, y: 51), control1: CGPoint(x: 14, y: 1), control2: CGPoint(x: 6, y: 23))
            path.addCurve(to: CGPoint(x: 18, y: 76), control1: CGPoint(x: 3, y: 65), control2: CGPoint(x: -6, y: 84))
            path.addCurve(to: CGPoint(x: 45, y: 76), control1: CGPoint(x: 25, y: 72), control2: CGPoint(x: 25, y: 94 + wave * 4))
            path.addCurve(to: CGPoint(x: 72, y: 76), control1: CGPoint(x: 54, y: 68), control2: CGPoint(x: 58, y: 95 - wave * 4))
            path.addCurve(to: CGPoint(x: 86, y: 51), control1: CGPoint(x: 93, y: 84), control2: CGPoint(x: 89, y: 69))
            path.addCurve(to: CGPoint(x: 45, y: 1), control1: CGPoint(x: 83, y: 23), control2: CGPoint(x: 76, y: 1))
            path.closeSubpath()
        }
    }
}
