import SwiftUI

/** Share one set of switch images between the main window and menu panel. */
@MainActor
final class GhostArtwork {
    private static var current: GhostArtwork?
    private let scheme: ColorScheme
    private var images: [String: CGImage] = [:]

    private init(scheme: ColorScheme) {
        self.scheme = scheme
    }

    /** Discard the previous palette before rendering the new one. */
    static func shared(for scheme: ColorScheme) -> GhostArtwork {
        if let current, current.scheme == scheme {
            return current
        }

        let artwork = GhostArtwork(scheme: scheme)
        current = artwork
        return artwork
    }

    /** Drop cached images once both switches have been hidden for a while. */
    static func clear() {
        current = nil
    }

    /** Rasterize each distinct frame once at Retina resolution. */
    func image(_ key: String, _ content: @autoclosure () -> some View) -> CGImage? {
        if let cached = images[key] { return cached }

        let renderer = ImageRenderer(content: content().environment(\.colorScheme, scheme))
        renderer.scale = 2

        let bitmap = renderer.cgImage
        images[key] = bitmap
        return bitmap
    }
}
