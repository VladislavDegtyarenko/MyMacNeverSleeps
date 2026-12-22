import SwiftUI

/** Move cached artwork at pointer speed without redrawing the gradients and shadows. */
struct GhostDrag: NSViewRepresentable {
    let progress: Double
    @Environment(\.colorScheme) private var scheme

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.layer = context.coordinator.root
        view.wantsLayer = true
        return view
    }

    func makeCoordinator() -> Layers {
        Layers()
    }

    func updateNSView(_ view: NSView, context: Context) {
        context.coordinator.move(progress, scheme: scheme, locale: context.environment.locale)
    }

    @MainActor final class Layers {
        let root = CALayer()
        private let base = CALayer(), tint = CALayer(), off = CALayer(), on = CALayer()
        private let shadow = CALayer(), body = CALayer(), sheet = CALayer(), glow = CALayer()
        private let cheeks = CALayer(), smile = CALayer()
        private let open = CALayer(), closed = CALayer()
        private var scheme: ColorScheme?
        private var locale: Locale?

        /** Build each Retina image once per appearance. */
        private func set(_ layer: CALayer, _ key: String, _ content: @autoclosure () -> some View) {
            guard let scheme, let bitmap = GhostArtwork.shared(for: scheme).image(key, content()) else { return }
            layer.contents = bitmap
            layer.bounds.size = CGSize(width: CGFloat(bitmap.width) / 2, height: CGFloat(bitmap.height) / 2)
        }

        /** Use the same shapes and fonts as the resting switch. */
        private func prepare(_ appearance: ColorScheme, locale: Locale) {
            self.locale = locale
            scheme = appearance
            root.sublayers = [base, tint, off, on, shadow, body]
            body.sublayers = [sheet, glow, cheeks, smile, closed, open]
            let track = GhostTrack(progress: 0, isPressed: true, isPaused: false)
            set(base, "base", track.backdrop(wake: 0).frame(width: 236, height: 108)
                .shadow(color: .indigo.opacity(0.25), radius: 10, y: 8).padding(32))
            set(tint, "tint", track.backdrop(wake: 1).frame(width: 236, height: 108))
            set(off, "off-\(locale.identifier)", GhostTrack.label(on: false).environment(\.locale, locale))
            set(on, "on-\(locale.identifier)", GhostTrack.label(on: true).environment(\.locale, locale))
            set(shadow, "shadow", Ellipse().fill(.indigo.opacity(0.54))
                .frame(width: 72, height: 8).blur(radius: 3).padding(10))
            let face = Ghost(wake: 1, time: 0, isPaused: false)
            set(cheeks, "cheeks", face.cheeks.frame(width: 76, height: 22))
            set(smile, "smile", face.smile)
            set(closed, "closed", GhostEyes(wake: 0, openness: 0).frame(width: 60, height: 40))
            set(open, "open", GhostEyes(wake: 0, openness: 1).frame(width: 60, height: 40))

            base.position = CGPoint(x: 118, y: 54)
            tint.position = base.position
            smile.position = CGPoint(x: 0, y: -3)
        }

        /** Keep travel continuous while selecting the nearest wave artwork. */
        func move(_ wake: Double, scheme: ColorScheme, locale: Locale) {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            defer { CATransaction.commit() }
            if self.scheme != scheme || self.locale != locale {
                prepare(scheme, locale: locale)
            }

            let time = Date.timeIntervalSinceReferenceDate
            let leap = sin(wake * .pi)
            let float = sin(time * 2.4) * wake
            let lift = 6 * wake + 3 * float + 9 * leap
            let breath = sin(time * 1.8) * (1 - wake)
            let x = 118 + (wake - 0.5) * GhostTrack.TRAVEL
            tint.opacity = Float(wake)
            off.opacity = Float(max(0, 1 - wake * 3))
            off.position = CGPoint(x: 166 + wake * 16, y: 54)
            on.opacity = Float(max(0, wake * 3 - 2))
            on.position = CGPoint(x: 70 - (1 - wake) * 16, y: 54)
            shadow.position = CGPoint(x: x, y: 13)
            shadow.setAffineTransform(CGAffineTransform(scaleX: 1 - lift / 45, y: 1))
            body.position = CGPoint(x: x, y: 52 + lift)
            body.setAffineTransform(CGAffineTransform(rotationAngle: (9 * leap - 2 * float) * .pi / 180)
                .translatedBy(x: 0, y: 42 * 0.9 * breath * 0.042)
                .scaledBy(x: (1 - breath * 0.018) * 0.9, y: (1 + breath * 0.042) * 0.9))

            let index = Int((sin(time * 3) * wake * 6).rounded())
            for (layer, value) in [(sheet, 0.0), (glow, 1.0)] {
                set(layer, "sheet-\(index)-\(value)",
                    Ghost(wake: value, time: 0, isPaused: false)
                        .sheet(wave: Double(index) / 6)
                        .compositingGroup()
                        .shadow(color: .cyan.opacity(value * 0.85), radius: 7)
                        .shadow(color: .indigo.opacity(value == 0 ? 0.36 : 0), radius: 4, y: 4)
                        .frame(width: 140, height: 140))
            }

            glow.opacity = Float(wake)
            cheeks.position = CGPoint(x: 0, y: 6 * wake - 8)
            smile.opacity = Float(wake)
            smile.setAffineTransform(CGAffineTransform(scaleX: wake, y: wake))
            let openness = wake * (1 - pow(max(0, cos(time * 1.45)), 160))
            closed.position = CGPoint(x: 0, y: wake * 8)
            closed.opacity = Float(1 - openness)
            let height = max(0.06, openness)
            open.position = CGPoint(x: 0, y: 1 + wake * 8 - height)
            open.opacity = Float(openness)
            open.setAffineTransform(CGAffineTransform(scaleX: 1, y: height))
        }
    }
}
