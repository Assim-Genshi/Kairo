import SwiftUI
import KairoFeatures
import KairoKit

/// Kairo macOS entry point — boots into the floating bottom recording toolbar panel
/// and menu bar controls managed by `KairoAppDelegate`.
@main
struct KairoApp: App {
    @NSApplicationDelegateAdaptor(KairoAppDelegate.self) private var appDelegate

    init() {
        _ = KairoClient.apiVersion
    }

    var body: some Scene {
        Settings {
            EmptyView()
        }
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button(MenuBarOption.settings.title(isToolbarVisible: true)) {
                    appDelegate.openSettings()
                }
                .keyboardShortcut(
                    KeyEquivalent(Character(MenuBarOption.settings.keyEquivalent)),
                    modifiers: .command
                )
            }
        }
    }
}
