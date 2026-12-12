import SwiftUI
import KairoDesignSystem
import KairoFeatures
import KairoKit

/// Kairo macOS entry point — boots into the floating bottom recording toolbar panel
/// and menu bar controls managed by `KairoAppDelegate`.
@main
struct KairoApp: App {
    @NSApplicationDelegateAdaptor(KairoAppDelegate.self) private var appDelegate

    init() {
        _ = KairoClient.apiVersion
        if Thread.isMainThread {
            MainActor.assumeIsolated {
                KairoShortcuts.migrateLegacyANSIDefaultsIfNeeded()
            }
        }
    }

    var body: some Scene {
        let openLibrary = KairoCommandCatalog.command(for: .windowOpenLibrary)
        let openRecording = KairoCommandCatalog.command(for: .windowOpenRecording)
        let openSettings = KairoCommandCatalog.command(for: .windowOpenSettings)
        let openAbout = KairoCommandCatalog.command(for: .windowOpenAbout)
        let checkForUpdates = KairoCommandCatalog.command(for: .appCheckForUpdates)

        Settings {
            EmptyView()
        }
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button(openAbout.resolvedMenuTitle()) {
                    KairoCommandDispatcher.shared.dispatch(.windowOpenAbout)
                }
                Button("Welcome Tour…") {
                    appDelegate.showTour()
                }
                CheckForUpdatesMenuButton(
                    command: checkForUpdates,
                    updateModel: appDelegate.updateModel
                )
            }
            CommandGroup(replacing: .newItem) {
                Button(openLibrary.resolvedMenuTitle()) {
                    KairoCommandDispatcher.shared.dispatch(.windowOpenLibrary)
                }
                .kairoKeyboardShortcut(for: openLibrary.shortcutName)

                Button(openRecording.resolvedMenuTitle()) {
                    KairoCommandDispatcher.shared.dispatch(.windowOpenRecording)
                }
                .kairoKeyboardShortcut(for: openRecording.shortcutName)
            }
            CommandGroup(replacing: .appSettings) {
                Button(openSettings.resolvedMenuTitle()) {
                    KairoCommandDispatcher.shared.dispatch(.windowOpenSettings)
                }
                .kairoKeyboardShortcut(for: openSettings.shortcutName)
            }
        }
    }
}
