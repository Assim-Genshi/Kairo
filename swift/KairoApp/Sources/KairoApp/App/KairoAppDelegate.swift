import AppKit
import KairoFeatures

/// Launches Kairo into the floating bottom recording toolbar panel,
/// menu bar status item, settings panel, project library, and standalone editor windows.
@MainActor
final class KairoAppDelegate: NSObject, NSApplicationDelegate {
    private let visibilityState = ToolbarVisibilityState(isVisible: true)
    private let themeModel = ThemeSettingsModel()

    private var toolbarController: RecordingToolbarPanelController?
    private var settingsController: SettingsPanelController?
    private var menuBarController: MenuBarController?
    private var editorManager: EditorWindowManager?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        themeModel.applyTheme()

        let editorManager = EditorWindowManager(
            themeModel: themeModel,
            onShowRecordingToolbar: { [weak self] in
                self?.visibilityState.show()
            }
        )
        self.editorManager = editorManager

        toolbarController = RecordingToolbarPanelController(
            visibilityState: visibilityState,
            themeModel: themeModel,
            onRecordingFinished: { [weak self] savedPath in
                self?.visibilityState.hide()
                self?.editorManager?.openProject(at: savedPath, isFreshRecording: true)
            }
        )
        settingsController = SettingsPanelController(themeModel: themeModel)
        menuBarController = MenuBarController(
            visibilityState: visibilityState,
            onOpenLibrary: { [weak self] in
                self?.editorManager?.showLibrary()
            },
            onOpenRecording: { [weak self] in
                self?.editorManager?.openRecordingPanel()
            },
            recentProjectsProvider: { [weak self] in
                self?.editorManager?.recentProjects() ?? []
            },
            onOpenRecentProject: { [weak self] path in
                self?.editorManager?.openProject(at: path, isFreshRecording: false)
            },
            onOpenSettings: { [weak self] in
                self?.openSettings()
            },
            onQuit: {
                NSApp.terminate(nil)
            }
        )
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        editorManager?.handleOpenURLs(urls)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            visibilityState.show()
        }
        return true
    }

    func openSettings() {
        settingsController?.show()
    }

    func openLibrary() {
        editorManager?.showLibrary()
    }

    func openRecording() {
        editorManager?.openRecordingPanel()
    }
}
