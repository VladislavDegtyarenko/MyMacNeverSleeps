import SwiftUI

/** Track the window and menu panel independently, including when another window covers them. */
struct GhostVisibility: NSViewRepresentable {
    @Binding var isVisible: Bool

    func makeNSView(context: Context) -> Observer {
        let view = Observer()
        view.visibility = $isVisible
        return view
    }

    func updateNSView(_ view: Observer, context: Context) {
        view.visibility = $isVisible
    }

    static func dismantleNSView(_ view: Observer, coordinator: ()) {
        view.visibility = nil
        view.refresh()
    }

    final class Observer: NSView {
        private static let visible = NSHashTable<Observer>.weakObjects()
        private static var cleanup: Task<Void, Never>?
        var visibility: Binding<Bool>?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            let events = NotificationCenter.default
            let name = NSWindow.didChangeOcclusionStateNotification
            events.removeObserver(self, name: name, object: nil)
            if let window {
                events.addObserver(self, selector: #selector(refresh), name: name, object: window)
            }
            DispatchQueue.main.async { self.refresh() }
        }

        @objc func refresh() {
            let shown = visibility != nil && window?.occlusionState.contains(.visible) == true
            visibility?.wrappedValue = shown

            if shown {
                Self.visible.add(self)
                Self.cleanup?.cancel()
                Self.cleanup = nil
                return
            }

            Self.visible.remove(self)
            guard Self.visible.allObjects.isEmpty, Self.cleanup == nil else { return }
            Self.cleanup = Task { @MainActor in
                do {
                    try await Task.sleep(for: .seconds(60))
                } catch {
                    return
                }

                GhostArtwork.clear()
                Self.cleanup = nil
            }
        }
    }
}
