import AppKit
import IOKit

@MainActor
enum TrackpadHaptics {
    private typealias CopyHIDEvent = @convention(c) (CGEvent) -> Unmanaged<CFTypeRef>?
    private typealias GetSenderID = @convention(c) (CFTypeRef) -> UInt64

    // AppKit does not expose a hardware identifier for ordinary pointer events.
    // Resolve these private functions at runtime so an OS change can disable feedback.
    private static let COPY_HID_EVENT = loadSymbol("CGEventCopyIOHIDEvent", as: CopyHIDEvent.self)
    private static let GET_SENDER_ID = loadSymbol("IOHIDEventGetSenderID", as: GetSenderID.self)

    /** Check the pointer event type and identify its hardware sender. */
    static func canPlay(for event: NSEvent?, expecting type: NSEvent.EventType) -> Bool {
        guard let event, event.type == type,
              let pointer = event.cgEvent,
              let hidEvent = COPY_HID_EVENT?(pointer)?.takeRetainedValue(),
              let senderID = GET_SENDER_ID?(hidEvent), senderID != 0 else {
            return false
        }

        let service = IOServiceGetMatchingService(kIOMainPortDefault, IORegistryEntryIDMatching(senderID))
        guard service != 0 else {
            return false
        }

        defer { IOObjectRelease(service) }
        if IOObjectConformsTo(service, "AppleMultitouchTrackpadHIDEventDriver") != 0 {
            return hasFlag("Built-In", on: service)
        }

        return IOObjectConformsTo(service, "AppleMultitouchDevice") != 0
            && hasFlag("MT Built-In", on: service)
            && hasFlag("ActuationSupported", on: service)
    }

    /** Read a boolean property from the event sender's registry entry. */
    private static func hasFlag(_ key: String, on service: io_service_t) -> Bool {
        IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() as? Bool == true
    }

    /** Look up an optional function in the frameworks already loaded by the app. */
    private static func loadSymbol<T>(_ name: String, as type: T.Type) -> T? {
        guard let address = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else {
            return nil
        }

        return unsafeBitCast(address, to: type)
    }
}
