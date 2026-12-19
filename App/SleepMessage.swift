import SwiftUI

enum SleepStatus: Equatable {
    case off, active, paused(Source), lowBattery(Int), unknown

    var isPaused: Bool {
        if case .paused = self {
            return true
        }

        return false
    }

    var title: LocalizedStringKey {
        switch self {
        case .off: "Your Mac can sleep"
        case .active: "Keeping your Mac awake"
        case .paused: "Paused"
        case .lowBattery(let threshold): "Battery limit reached (\(threshold)%)"
        case .unknown: "Sleep status unknown"
        }
    }
}

struct SleepMessage: View {
    let status: SleepStatus

    private var message: (icon: String, color: Color, detail: LocalizedStringKey) {
        switch status {
        case .off:
            ("moon.zzz.fill", .indigo, "Your Mac may sleep when you close the lid.")
        case .active:
            ("checkmark.circle.fill", .green, "You can close the lid and keep tasks running.")
        case .paused(let source):
            ("pause.circle.fill", .orange, source == .ac
                ? "Connect the power adapter to resume." : "Switch to battery power to resume.")
        case .lowBattery:
            ("battery.25percent", .orange, "Charge your Mac, then turn the switch back on.")
        case .unknown:
            ("exclamationmark.triangle.fill", .orange, "Check your Mac’s power settings.")
        }
    }

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: message.icon)
                    .foregroundStyle(message.color)
                    .accessibilityHidden(true)
                Text(status.title).font(.headline)
            }
            Text(message.detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(width: 312)
        .fixedSize(horizontal: false, vertical: true)
        .frame(minHeight: 54)
        .accessibilityElement(children: .combine)
    }
}
