import SwiftUI

@main
struct MyMacNeverSleeps: App {
    @AppStorage(AppLanguage.STORAGE_KEY) private var language = AppLanguage.system
    @AppStorage("appAppearance") private var appearance = AppAppearance.system
    @StateObject private var session = Session()
    @StateObject private var updates = Updates()

    var body: some Scene {
        Window("MyMacNeverSleeps", id: "main") {
            AwakeControls(session: session)
                .frame(width: 336, height: 224)
                .onAppear { updates.start(session: session) }
                .toolbar {
                    SettingsLink {
                        Label("Settings", systemImage: "gearshape")
                    }
                    .help("Settings")
                }
                .environment(\.locale, language.locale)
        }
        .windowResizability(.contentSize)

        MenuBarExtra {
            MenuPanel(session: session)
                .environment(\.locale, language.locale)
        } label: {
            Image(nsImage: MenuGhost.image(for: session.status))
                .accessibilityLabel(Text("MyMacNeverSleeps, \(Text(session.status.title))"))
                .environment(\.locale, language.locale)
        }
        .menuBarExtraStyle(.window)
        .onChange(of: appearance, initial: true) {
            NSApp.appearance = appearance.appearance
        }
        .onChange(of: session.error) { _, error in
            guard let error else {
                return
            }

            // The main window and menu panel can both be closed.
            session.error = nil
            let alert = NSAlert()
            alert.messageText = "MyMacNeverSleeps"
            alert.informativeText = error
            alert.addButton(withTitle: AppLanguage.localized("OK"))
            NSApp.activate()
            alert.runModal()
        }

        Settings {
            Preferences(session: session, updates: updates, language: $language, appearance: $appearance)
                .environment(\.locale, language.locale)
        }
    }
}
