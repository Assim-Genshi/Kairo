import AppKit
import KairoFeatures

/// Launches Kairo into the floating bottom recording toolbar panel,
/// menu bar status item, and settings panel.
@MainActor
final class KairoAppDelegate: NSObject, NSApplicationDelegate {
    private let visibilityState = ToolbarVisibilityState(isVisible: true)
    private let themeModel = ThemeSettingsModel()

    private var toolbarController: RecordingToolbarPanelController?
    private var settingsController: SettingsPanelController?
    private var menuBarController: MenuBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        themeModel.applyTheme()

        toolbarController = RecordingToolbarPanelController(
            visibilityState: visibilityState,
            themeModel: themeModel
        )
        settingsController = SettingsPanelController(themeModel: themeModel)
        menuBarController = MenuBarController(
            visibilityState: visibilityState,
            onOpenSettings: { [weak self] in
                self?.openSettings()
            },
            onQuit: {
                NSApp.terminate(nil)
            }
        )
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        visibilityState.show()
        return true
    }

    func openSettings() {
        settingsController?.show()
    }
}
