import AppKit
import KairoDesignSystem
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
    private var pendingOpenURLs: [URL] = []
    private let globalShortcutCoordinator = KairoGlobalShortcutCoordinator()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Begin decoding KubaiIcons' 5 MB vector catalog off the main thread immediately
        // so the floating recording toolbar appears without waiting on JSON decompression.
        KairoIconCatalogLoader.shared.prepareAsync()

        NSApp.setActivationPolicy(.regular)
        KairoShortcuts.migrateLegacyANSIDefaultsIfNeeded()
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
        KairoCommandDispatcher.shared.registerAppTarget(
            KairoAppCommandTarget(
                toggleToolbar: { [weak self] in
                    self?.visibilityState.toggle()
                },
                openLibrary: { [weak self] in
                    self?.openLibrary()
                },
                openRecording: { [weak self] in
                    self?.openRecording()
                },
                openSettings: { [weak self] in
                    self?.openSettings()
                },
                quit: {
                    NSApp.terminate(nil)
                }
            )
        )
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

        globalShortcutCoordinator.start(
            onToggleRecording: { [weak self] in
                self?.toolbarController?.toggleRecording()
            },
            onToggleRecordingPause: { [weak self] in
                self?.toolbarController?.togglePause()
            }
        )

        if !pendingOpenURLs.isEmpty {
            let urls = pendingOpenURLs
            pendingOpenURLs.removeAll()
            editorManager.handleOpenURLs(urls)
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        if let editorManager {
            editorManager.handleOpenURLs(urls)
        } else {
            pendingOpenURLs.append(contentsOf: urls)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            visibilityState.show()
        }
        return true
    }

    func openSettings() {
        let controller = settingsController ?? {
            let created = SettingsPanelController(themeModel: themeModel)
            settingsController = created
            return created
        }()
        controller.show()
    }

    func openLibrary() {
        editorManager?.showLibrary()
    }

    func openRecording() {
        editorManager?.openRecordingPanel()
    }
}
