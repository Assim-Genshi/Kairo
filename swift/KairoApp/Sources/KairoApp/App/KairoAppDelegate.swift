import AppKit
import KairoDesignSystem
import KairoFeatures

/// Launches Kairo into the floating bottom recording toolbar panel,
/// menu bar status item, settings panel, project library, and standalone editor windows.
@MainActor
final class KairoAppDelegate: NSObject, NSApplicationDelegate {
    private let visibilityState = ToolbarVisibilityState(isVisible: true)
    private let themeModel = ThemeSettingsModel()
    let updateModel = UpdateSettingsModel()

    private var toolbarController: RecordingToolbarPanelController?
    private var settingsController: SettingsPanelController?
    private var onboardingManager: OnboardingManager?
    private var menuBarController: MenuBarController?
    private var editorManager: EditorWindowManager?
    private var pendingOpenURLs: [URL] = []
    private let globalShortcutCoordinator = KairoGlobalShortcutCoordinator()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        KairoShortcuts.migrateLegacyANSIDefaultsIfNeeded()
        DispatchQueue.main.async {
            KairoShortcuts.prewarmRenderCache()
        }
        themeModel.applyTheme()
        updateModel.startIfConfigured()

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
                openAbout: { [weak self] in
                    self?.openAbout()
                },
                checkForUpdates: { [weak self] in
                    self?.updateModel.checkForUpdates()
                },
                quit: {
                    NSApp.terminate(nil)
                }
            )
        )
        let onboardingManager = OnboardingManager(themeModel: themeModel)
        self.onboardingManager = onboardingManager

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
            onShowTour: { [weak self] in
                self?.showTour()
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
        } else {
            onboardingManager.showTourIfNeeded()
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

    func openSettings(tab: SettingsTab? = nil) {
        let controller = settingsController ?? {
            let created = SettingsPanelController(
                themeModel: themeModel,
                updateModel: updateModel,
                onShowTour: { [weak self] in
                    self?.showTour()
                }
            )
            settingsController = created
            return created
        }()
        controller.show(tab: tab)
    }

    func showTour() {
        onboardingManager?.showTour()
    }

    func openAbout() {
        openSettings(tab: .about)
    }

    func openLibrary() {
        editorManager?.showLibrary()
    }

    func openRecording() {
        editorManager?.openRecordingPanel()
    }
}
