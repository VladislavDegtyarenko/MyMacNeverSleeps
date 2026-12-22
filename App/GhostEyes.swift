import SwiftUI

struct GhostEyes: View {
    let wake: Double
    let openness: Double
    private let INK = Color(red: 0.13, green: 0.08, blue: 0.26)

    var body: some View {
        ZStack {
            ForEach([-1, 1], id: \.self) { side in
                let direction = Double(side)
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
        }
    }
}
