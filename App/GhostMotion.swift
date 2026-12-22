import SwiftUI

/** Let the window server animate the settled switch without waking SwiftUI every frame. */
struct GhostMotion: NSViewRepresentable {
    let awake: Bool
    @Environment(\.colorScheme) private var scheme

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.layer = CALayer()
        view.wantsLayer = true
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        guard let root = view.layer else { return }
        let state = "\(awake)-\(scheme)"
        guard root.name != state else { return }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        root.name = state
        root.sublayers = nil

        let artwork = GhostArtwork.shared(for: scheme)
        let shadow = CALayer()
        shadow.frame = CGRect(x: 24, y: 17, width: 92, height: 24)
        shadow.contents = artwork.image(awake ? "shadowOn" : "shadowOff", Ellipse().fill(.indigo.opacity(0.54))
            .frame(width: awake ? 62.4 : 72, height: 8).blur(radius: 3)
            .frame(width: 92, height: 24))
        root.addSublayer(shadow)

        let body = CALayer()
        body.bounds = CGRect(x: 0, y: 0, width: 140, height: 140)
        body.position = CGPoint(x: 70, y: awake ? 74 : 68)
        root.addSublayer(body)

        if awake {
            let eyes = CALayer()
            eyes.frame = CGRect(x: 40, y: 50, width: 60, height: 40)
            body.addSublayer(eyes)
            let waves = (0...12).compactMap { index in
                sprite(index: index, time: asin(Double(index) / 6 - 1) / 3)
            }
            let blinks = (0...10).compactMap { index in
                artwork.image("blink-\(index)", GhostEyes(wake: 1, openness: Double(index) / 10)
                    .frame(width: 60, height: 40).scaleEffect(0.94))
            }
            animateFrames(body, speed: 3, frames: waves) { (sin($0) + 1) / 2 }
            animateFrames(eyes, speed: 1.45, frames: blinks) { 1 - pow(max(0, cos($0)), 160) }
            oscillate(body, "position.y", speed: 2.4, center: 74, amplitude: 3)
            oscillate(body, "transform.rotation", speed: 2.4, center: 0, amplitude: -.pi / 90)
            oscillate(shadow, "transform.scale.x", speed: 2.4, center: 1, amplitude: -4.8 / 62.4)
        } else {
            body.contents = sprite(index: 0, time: 0)
            // Keep the bottom of the 84-point ghost fixed as it breathes.
            body.anchorPoint.y = 0.5 - 42 * 0.94 / 140
            body.position.y -= 42 * 0.94
            oscillate(body, "transform.scale.x", speed: 1.8, center: 1, amplitude: -0.018)
            oscillate(body, "transform.scale.y", speed: 1.8, center: 1, amplitude: 0.042)
        }
        CATransaction.commit()
    }

    /** Render the same artwork used while dragging, with room for both shadows. */
    private func sprite(index: Int, time: Double) -> CGImage? {
        GhostArtwork.shared(for: scheme).image(awake ? "wave-\(index)" : "sleeping",
            Ghost(wake: awake ? 1 : 0, time: time, isPaused: false, showEyes: !awake)
                .compositingGroup()
                .scaleEffect(0.94)
                .shadow(color: .cyan.opacity(awake ? 0.85 : 0), radius: 7)
                .shadow(color: .indigo.opacity(0.36), radius: 4, y: 4)
                .frame(width: 140, height: 140))
    }

    /** Interpolate the original sinusoidal motion between evenly spaced samples. */
    private func oscillate(_ layer: CALayer, _ key: String, speed: Double, center: Double, amplitude: Double) {
        let animation = CAKeyframeAnimation(keyPath: key)
        animation.values = (0...60).map { center + amplitude * sin(Double($0) * .pi / 30) }
        repeatCycle(animation, on: layer, speed: speed)
    }

    /** Reuse images for repeated wave and blink positions at the original 30 FPS. */
    private func animateFrames(_ layer: CALayer, speed: Double, frames: [CGImage], value: (Double) -> Double) {
        guard !frames.isEmpty else { return }

        let count = Int((30 * 2 * Double.pi / speed).rounded())
        let animation = CAKeyframeAnimation(keyPath: "contents")
        animation.calculationMode = .discrete
        animation.values = (0..<count).map { index in
            let phase = Double(index) * 2 * .pi / Double(count)
            return frames[Int((value(phase) * Double(frames.count - 1)).rounded())]
        }
        layer.contents = frames.last
        repeatCycle(animation, on: layer, speed: speed)
    }

    /** Align each cycle with the SwiftUI artwork when a drag starts or ends. */
    private func repeatCycle(_ animation: CAKeyframeAnimation, on layer: CALayer, speed: Double) {
        animation.duration = 2 * .pi / speed
        animation.beginTime = CACurrentMediaTime()
        animation.timeOffset = Date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: animation.duration)
        animation.repeatCount = .infinity
        layer.add(animation, forKey: animation.keyPath)
    }
}
