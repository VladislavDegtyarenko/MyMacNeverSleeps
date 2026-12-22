import AppKit

enum MenuGhost {
    private static let active = draw { body in
        for x in [5, 10] {
            body.appendOval(in: NSRect(x: x, y: 8, width: 3, height: 4))
        }
    }

    private static let paused = draw { body in
        for x in [5, 10] {
            body.appendRect(NSRect(x: x, y: 6, width: 3, height: 8))
        }
    }

    private static let off = draw { body in
        for x in [4, 10] {
            body.appendRect(NSRect(x: x, y: 8, width: 4, height: 2))
        }
    }

    private static let unknown = draw { body in
        body.appendRect(NSRect(x: 8, y: 8, width: 2, height: 6))
        body.appendRect(NSRect(x: 8, y: 5, width: 2, height: 2))
    }

    /** Reuse one template for each distinct face. */
    static func image(for status: SleepStatus) -> NSImage {
        switch status {
        case .active: active
        case .paused: paused
        case .off, .lowBattery: off
        case .unknown: unknown
        }
    }

    /** Use transparent facial features so macOS can tint the silhouette. */
    private static func draw(_ addFace: @escaping (NSBezierPath) -> Void) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            let body = NSBezierPath()
            body.appendArc(withCenter: NSPoint(x: 9, y: 10), radius: 8, startAngle: 0, endAngle: 180)
            body.line(to: NSPoint(x: 1, y: 2))
            body.curve(to: NSPoint(x: 9, y: 2), controlPoint1: NSPoint(x: 3, y: -3), controlPoint2: NSPoint(x: 5, y: 6))
            body.curve(to: NSPoint(x: 17, y: 2), controlPoint1: NSPoint(x: 13, y: -2), controlPoint2: NSPoint(x: 15, y: 5))
            body.close()
            body.windingRule = .evenOdd
            addFace(body)
            NSColor.black.setFill()
            body.fill()
            return true
        }
        image.isTemplate = true
        return image
    }
}
