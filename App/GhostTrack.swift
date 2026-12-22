import SwiftUI

struct GhostTrack: View, Animatable {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false
    static let TRAVEL: Double = 118

    var progress: Double
    var isPressed: Bool
    let isPaused: Bool
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    private let VIOLET = Color(red: 0.22, green: 0.08, blue: 0.65)
    private let LILAC = Color(red: 0.84, green: 0.8, blue: 0.99)

    var body: some View {
        let wake = min(1, max(0, progress))
        let leap = reduceMotion ? 0 : sin(wake * .pi)

        Group {
            if isPressed && !reduceMotion && !isPaused {
                GhostDrag(progress: wake)
                    .allowsHitTesting(false)
                    .frame(width: 236, height: 108)
                    .transition(.identity)
            } else {
                track(wake: wake, leap: leap)
                    .transition(.identity)
            }
        }
        .background(GhostVisibility(isVisible: $isVisible))
    }

    /** Keep the track artwork shared between direct manipulation and the spring. */
    func backdrop(wake: Double) -> some View {
        Capsule()
            .fill(LILAC.gradient)
            .overlay {
                Capsule()
                    .fill(LinearGradient(colors: [VIOLET, .indigo, .blue, .cyan],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .opacity(wake)
            }
            .overlay {
                Capsule()
                    .stroke(.indigo.opacity(0.54), lineWidth: 9)
                    .blur(radius: 5)
                    .offset(y: 4)
                    .clipShape(Capsule())
            }
            .overlay {
                Capsule().strokeBorder(LinearGradient(colors: [.white, .white.opacity(0.24), .white.opacity(0.85)],
                                                      startPoint: .top, endPoint: .bottom), lineWidth: 4)
            }
    }

    /** Fit the same localized label into both the resting and dragged switch. */
    static func label(on: Bool) -> some View {
        (on ? Text("ON") : Text("OFF"))
            .foregroundStyle(on ? Color.white : Color(red: 0.19, green: 0.1, blue: 0.32))
            .font(.system(size: 38, weight: .bold, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.55)
            .frame(width: 92)
    }

    /** Draw the resting switch and animate it into place on release. */
    private func track(wake: Double, leap: Double) -> some View {
        ZStack {
            backdrop(wake: wake)
                .shadow(color: .indigo.opacity(0.25), radius: 10, y: 8)

            Self.label(on: false)
                .opacity(max(0, 1 - wake * 3)).offset(x: 48 + wake * 16)
            Self.label(on: true)
                .opacity(max(0, wake * 3 - 2)).offset(x: -48 - (1 - wake) * 16)
        }
        .frame(width: 236, height: 108)
        .overlay {
            if isVisible && !reduceMotion && !isPaused && !isPressed && (progress == 0 || progress == 1) {
                GhostMotion(awake: progress == 1)
                    .frame(width: 140, height: 140)
                    .offset(x: (progress - 0.5) * Self.TRAVEL)
                    .allowsHitTesting(false)
                    .transition(.identity)
            } else {
                let time = reduceMotion || isPaused ? 1.0 : Date.timeIntervalSinceReferenceDate
                let float = reduceMotion || isPaused ? 0 : sin(time * 2.4) * wake
                let lift = (isPaused ? 0 : 6 * wake) + 3 * float + 9 * leap
                let breath = sin(time * 1.8) * (1 - wake)

                ZStack {
                    Ellipse()
                        .fill(.indigo.opacity(0.54))
                        .frame(width: 72 - lift * 1.6, height: 8)
                        .blur(radius: 3)
                        .offset(y: 41)

                    Ghost(wake: wake, time: wake == 0 ? 0 : time, isPaused: isPaused)
                        .drawingGroup()
                        .scaleEffect(x: 1 - breath * 0.018, y: 1 + breath * 0.042, anchor: .bottom)
                        .scaleEffect(isPressed && !reduceMotion ? 0.9 : 0.94)
                        .shadow(color: .cyan.opacity(wake * 0.85), radius: 7)
                        .shadow(color: .indigo.opacity(0.36), radius: 4, y: 4)
                        .rotationEffect(.degrees(2 * float - 9 * leap))
                        .offset(y: 2 - lift)
                }
                .offset(x: (progress - 0.5) * Self.TRAVEL)
                .transition(.identity)
            }
        }
    }
}
