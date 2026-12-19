import SwiftUI

struct AwakeControls: View {
    @ObservedObject var session: Session

    var body: some View {
        VStack(spacing: 16) {
            Toggle("Keep Mac awake", isOn: Binding(get: { session.isOn }, set: session.toggle))
                .toggleStyle(GhostSwitch(isPaused: session.status.isPaused))

            SleepMessage(status: session.status)
        }
    }
}
