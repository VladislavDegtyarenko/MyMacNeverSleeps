import AppKit
import SwiftUI

struct GhostSwitch: ToggleStyle {
    let isPaused: Bool

    func makeBody(configuration: Configuration) -> some View {
        GhostSwitchControl(isOn: configuration.$isOn, isPaused: isPaused)
            .accessibilityRepresentation {
                Toggle(isOn: configuration.$isOn) { configuration.label }
                    .toggleStyle(.switch)
            }
    }
}

private struct GhostSwitchControl: View {
    @Binding var isOn: Bool
    let isPaused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled
    @GestureState private var drag: Drag?
    @State private var pointerMonitor: Any?
    @State private var pressedOnTrackpad = false

    private let DRAG_THRESHOLD: CGFloat = 4
    private let MIDPOINT = 0.5

    private struct Drag {
        let startedOn: Bool
        var translation: CGFloat = 0
        var moved = false
        var crossedMidpoint = false
    }

    var body: some View {
        let currentDrag = drag.flatMap { $0.startedOn == isOn ? $0 : nil }
        let progress = currentDrag.map { self.progress(from: $0.startedOn, translation: $0.translation) }
        let settle = reduceMotion || currentDrag != nil ? nil : Animation.spring(duration: 0.56, bounce: 0.22)

        Button {
            isOn.toggle()
        } label: {
            GhostTrack(progress: progress ?? (isOn ? 1 : 0), isPressed: currentDrag != nil, isPaused: isPaused)
                .animation(settle, value: isOn)
                .animation(settle, value: currentDrag != nil)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .overlay {
            GeometryReader { geometry in
                Capsule()
                    .fill(.clear)
                    .contentShape(Capsule())
                    .gesture(pointerGesture(in: geometry.size))
                    .accessibilityHidden(true)
            }
            .allowsHitTesting(isEnabled)
        }
        .onAppear {
            // Read the sender from the original press. SwiftUI can deliver drag updates later.
            pointerMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .leftMouseUp]) { event in
                pressedOnTrackpad = TrackpadHaptics.canPlay(for: event, expecting: .leftMouseDown)
                return event
            }
        }
        .onDisappear {
            if let pointerMonitor {
                NSEvent.removeMonitor(pointerMonitor)
            }

            pointerMonitor = nil
            pressedOnTrackpad = false
        }
    }

    /** Follow the pointer during a drag and commit only on release. */
    private func pointerGesture(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($drag) { value, state, _ in
                var next = state ?? Drag(startedOn: isOn)
                next.translation = value.translation.width
                next.moved = next.moved || moved(value.translation)
                let position = progress(from: next.startedOn, translation: next.translation)
                let crossedMidpoint = next.startedOn ? position < MIDPOINT : position > MIDPOINT
                if next.startedOn == isOn, crossedMidpoint, !next.crossedMidpoint {
                    next.crossedMidpoint = true
                    if pressedOnTrackpad {
                        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                    }
                }

                state = next
            }
            .onEnded { value in
                let startedOn = drag?.startedOn ?? isOn
                guard startedOn == isOn else {
                    return
                }

                if drag?.moved == true || moved(value.translation) {
                    let end = progress(from: startedOn, translation: value.predictedEndTranslation.width)
                    let next = end == MIDPOINT ? startedOn : end > MIDPOINT
                    if next != isOn {
                        isOn = next
                    }
                } else if Capsule().path(in: CGRect(origin: .zero, size: size)).contains(value.location) {
                    commitClick(!startedOn)
                }
            }
    }

    /** Play feedback if a click or tap changes the bound switch state. */
    private func commitClick(_ next: Bool) {
        guard next != isOn else {
            return
        }

        let release = NSApp.currentEvent
        let canPlay = TrackpadHaptics.canPlay(for: release, expecting: .leftMouseUp)
        isOn = next
        if canPlay, isOn == next, NSApp.currentEvent === release {
            NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        }
    }

    /** Distinguish a deliberate drag from minor pointer jitter. */
    private func moved(_ translation: CGSize) -> Bool {
        max(abs(translation.width), abs(translation.height)) >= DRAG_THRESHOLD
    }

    /** Clamp travel between the two ends of the track. */
    private func progress(from isOn: Bool, translation: CGFloat) -> Double {
        let start = isOn ? 1.0 : 0
        return min(1, max(0, start + Double(translation) / GhostTrack.TRAVEL))
    }
}
