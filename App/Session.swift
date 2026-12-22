import AppKit
import IOKit.ps

@MainActor
final class Session: ObservableObject {
    @Published private(set) var isOn = false
    @Published private(set) var status: SleepStatus = .off
    @Published var error: String?
    @Published var source: Source {
        didSet {
            UserDefaults.standard.set(source.rawValue, forKey: "source")
            refresh()
        }
    }
    @Published var threshold: Int {
        didSet {
            UserDefaults.standard.set(threshold, forKey: "threshold")
            refresh()
        }
    }

    private let ENABLE = Int8(UInt8(ascii: "1"))
    private let DISABLE = Int8(UInt8(ascii: "0"))
    private let BUSY = Int8(UInt8(ascii: "B"))
    private var activity: NSObjectProtocol?
    private var socket: Int32 = -1
    private var powerEvents: CFRunLoopSource?
    private var timer: Timer?

    init() {
        let defaults = UserDefaults.standard
        defaults.register(defaults: ["threshold": 20])
        threshold = min(99, max(1, defaults.integer(forKey: "threshold")))
        let savedSource = defaults.string(forKey: "source") ?? ""
        let legacySources = ["Сеть и аккумулятор": Source.both, "Только сеть": .ac, "Только аккумулятор": .battery]
        source = Source(rawValue: savedSource) ?? legacySources[savedSource] ?? .both

        if legacySources[savedSource] != nil {
            defaults.set(source.rawValue, forKey: "source")
        }

        powerEvents = IOPSNotificationCreateRunLoopSource({ context in
            guard let context else {
                return
            }

            let session = Unmanaged<Session>.fromOpaque(context).takeUnretainedValue()
            Task { @MainActor in session.refresh() }
        }, Unmanaged.passUnretained(self).toOpaque())?.takeRetainedValue()
        if let powerEvents {
            CFRunLoopAddSource(CFRunLoopGetMain(), powerEvents, .commonModes)
        }

        let events = NSWorkspace.shared.notificationCenter
        events.addObserver(self, selector: #selector(willSleep), name: NSWorkspace.willSleepNotification, object: nil)
        events.addObserver(self, selector: #selector(refresh), name: NSWorkspace.didWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(stop), name: NSApplication.willTerminateNotification, object: nil)
    }

    func toggle(_ enabled: Bool) {
        guard enabled else {
            stop()
            return
        }

        if !FileManager.default.fileExists(atPath: Installer.PLIST) {
            let alert = NSAlert()
            alert.messageText = AppLanguage.localized("Install the system service?")
            alert.informativeText = AppLanguage.localized("MyMacNeverSleeps needs a system service to manage sleep. macOS will ask for an administrator password. Do not place an awake Mac in a bag.")
            alert.addButton(withTitle: AppLanguage.localized("Install"))
            alert.addButton(withTitle: AppLanguage.localized("Cancel"))
            guard alert.runModal() == .alertFirstButtonReturn else {
                return
            }

            do {
                try Installer.install()
            } catch {
                self.error = error.localizedDescription
                return
            }
        }

        activity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep,
            reason: AppLanguage.localized("Monitor battery charge and power source")
        )
        isOn = true
        let heartbeat = Timer(timeInterval: 4, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        timer = heartbeat
        RunLoop.main.add(heartbeat, forMode: .common)
        refresh()
    }

    /** Recheck power events and renew the service lease while the app responds. */
    @objc func refresh() {
        guard isOn else {
            return
        }

        let power = Power.read()
        switch power?.mode(source: source, threshold: threshold) ?? .unavailable {
        case .unavailable:
            stop()
            error = AppLanguage.localized("Could not read the power source or battery charge.")
        case .low:
            finish(with: .lowBattery(threshold))
        case .paused:
            if releaseSleep() {
                updateStatus(.paused(source))
            } else {
                finish(with: .unknown)
            }
        case .active:
            activate()
        }
    }

    /** Require an acknowledgement before showing that sleep is blocked. */
    private func activate() {
        if socket < 0 {
            for _ in 0..<10 {
                socket = connectService()
                if socket >= 0 {
                    break
                }

                usleep(50_000)
            }
        }

        let response = socket < 0 ? -1 : sendCommand(socket, ENABLE)
        guard response == ENABLE, sleepDisabled() == 1 else {
            if response != ENABLE {
                close(socket)
                socket = -1
            }

            stop()
            if response == BUSY {
                error = AppLanguage.localized("Another app or a macOS setting is already preventing sleep.")
            } else if error == nil {
                error = response < 0 ? AppLanguage.localized("Could not connect to the system service.") : AppLanguage.localized("macOS did not confirm that sleep is blocked.")
            }

            return
        }

        updateStatus(.active)
    }

    /** Keep repeated service confirmations from refreshing the interface. */
    private func updateStatus(_ next: SleepStatus) {
        if status != next {
            status = next
        }
    }

    /** Release the connection even if the service fails to acknowledge Off. */
    private func releaseSleep() -> Bool {
        guard socket >= 0 else {
            return true
        }

        let response = sendCommand(socket, DISABLE)
        close(socket)
        socket = -1
        if response != DISABLE && sleepDisabled() != 0 {
            error = AppLanguage.localized("Could not confirm that sleep is allowed again. Check your power settings.")
            return false
        }

        return true
    }

    @objc func stop() {
        finish(with: .off)
    }

    /** Keep the status unknown if the service could not confirm restoration. */
    private func finish(with reason: SleepStatus) {
        isOn = false
        timer?.invalidate()
        timer = nil
        if let activity {
            ProcessInfo.processInfo.endActivity(activity)
            self.activity = nil
        }

        updateStatus(releaseSleep() ? reason : .unknown)
    }

    @objc private func willSleep() {
        if socket >= 0 {
            stop()
            error = AppLanguage.localized("The Mac went to sleep while sleep was blocked. Keep awake is now off.")
        }
    }
}
