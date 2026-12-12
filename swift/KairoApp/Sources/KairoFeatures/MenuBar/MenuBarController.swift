import AppKit
import KairoDesignSystem
import KairoKit

/// Manages Kairo's system menu bar status item and dropdown actions.
@MainActor
public final class MenuBarController: NSObject, NSMenuDelegate {
    private let visibilityState: ToolbarVisibilityState
    private let onOpenLibrary: () -> Void
    private let onOpenRecording: () -> Void
    private let recentProjectsProvider: () -> [ProjectSummaryDto]
    private let onOpenRecentProject: (String) -> Void
    private let onOpenSettings: () -> Void
    private let onShowTour: (() -> Void)?
    private let onQuit: () -> Void

    private let statusItem: NSStatusItem
    private let toggleToolbarItem: NSMenuItem
    private let openLibraryItem: NSMenuItem
    private let openRecordingItem: NSMenuItem
    private let recentRecordingsItem: NSMenuItem
    private let recentSubmenu: NSMenu
    private let settingsItem: NSMenuItem
    private let welcomeTourItem: NSMenuItem?
    private let quitItem: NSMenuItem

    public init(
        visibilityState: ToolbarVisibilityState,
        onOpenLibrary: @escaping () -> Void = {},
        onOpenRecording: @escaping () -> Void = {},
        recentProjectsProvider: @escaping () -> [ProjectSummaryDto] = { [] },
        onOpenRecentProject: @escaping (String) -> Void = { _ in },
        onOpenSettings: @escaping () -> Void,
        onShowTour: (() -> Void)? = nil,
        onQuit: @escaping () -> Void
    ) {
        self.visibilityState = visibilityState
        self.onOpenLibrary = onOpenLibrary
        self.onOpenRecording = onOpenRecording
        self.recentProjectsProvider = recentProjectsProvider
        self.onOpenRecentProject = onOpenRecentProject
        self.onOpenSettings = onOpenSettings
        self.onShowTour = onShowTour
        self.onQuit = onQuit

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        toggleToolbarItem = NSMenuItem(
            title: MenuBarOption.toggleToolbar.title(isToolbarVisible: visibilityState.isVisible),
            action: nil,
            keyEquivalent: ""
        )
        openLibraryItem = NSMenuItem(
            title: MenuBarOption.openLibrary.title(isToolbarVisible: visibilityState.isVisible),
            action: nil,
            keyEquivalent: ""
        )
        openRecordingItem = NSMenuItem(
            title: MenuBarOption.openRecording.title(isToolbarVisible: visibilityState.isVisible),
            action: nil,
            keyEquivalent: ""
        )
        recentRecordingsItem = NSMenuItem(
            title: MenuBarOption.recentRecordings.title(isToolbarVisible: visibilityState.isVisible),
            action: nil,
            keyEquivalent: ""
        )
        recentSubmenu = NSMenu()
        settingsItem = NSMenuItem(
            title: MenuBarOption.settings.title(isToolbarVisible: visibilityState.isVisible),
            action: nil,
            keyEquivalent: ""
        )
        welcomeTourItem = onShowTour == nil
            ? nil
            : NSMenuItem(
                title: "Welcome Tour…",
                action: nil,
                keyEquivalent: ""
            )
        quitItem = NSMenuItem(
            title: MenuBarOption.quit.title(isToolbarVisible: visibilityState.isVisible),
            action: nil,
            keyEquivalent: ""
        )

        super.init()

        toggleToolbarItem.setShortcut(for: MenuBarOption.toggleToolbar.shortcutName)
        openLibraryItem.setShortcut(for: MenuBarOption.openLibrary.shortcutName)
        openRecordingItem.setShortcut(for: MenuBarOption.openRecording.shortcutName)
        settingsItem.setShortcut(for: MenuBarOption.settings.shortcutName)
        quitItem.setShortcut(for: MenuBarOption.quit.shortcutName)

        configureStatusButton()
        configureMenu()
    }

    public func menuNeedsUpdate(_ menu: NSMenu) {
        toggleToolbarItem.title = MenuBarOption.toggleToolbar.title(
            isToolbarVisible: visibilityState.isVisible
        )
        rebuildRecentSubmenu()
    }

    private func configureStatusButton() {
        guard let button = statusItem.button else { return }

        button.toolTip = MenuBarOption.statusTitle
        button.setAccessibilityTitle(MenuBarOption.statusTitle)

        if let templateImage = Self.makeStatusBarImage() {
            button.image = templateImage
        } else {
            button.title = MenuBarOption.statusTitle
        }
    }

    private func configureMenu() {
        toggleToolbarItem.target = self
        toggleToolbarItem.action = #selector(handleToggleToolbar)

        openLibraryItem.target = self
        openLibraryItem.action = #selector(handleOpenLibrary)

        openRecordingItem.target = self
        openRecordingItem.action = #selector(handleOpenRecording)

        recentRecordingsItem.submenu = recentSubmenu

        settingsItem.target = self
        settingsItem.action = #selector(handleOpenSettings)

        if let welcomeTourItem {
            welcomeTourItem.target = self
            welcomeTourItem.action = #selector(handleShowTour)
        }

        quitItem.target = self
        quitItem.action = #selector(handleQuit)

        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(toggleToolbarItem)
        menu.addItem(.separator())
        menu.addItem(openLibraryItem)
        menu.addItem(openRecordingItem)
        menu.addItem(recentRecordingsItem)
        menu.addItem(.separator())
        menu.addItem(settingsItem)
        if let welcomeTourItem {
            menu.addItem(welcomeTourItem)
        }
        menu.addItem(.separator())
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func rebuildRecentSubmenu() {
        recentSubmenu.removeAllItems()
        let projects = recentProjectsProvider()
        if projects.isEmpty {
            let emptyItem = NSMenuItem(title: "No Recent Recordings", action: nil, keyEquivalent: "")
            emptyItem.isEnabled = false
            recentSubmenu.addItem(emptyItem)
            return
        }
        for project in projects {
            let title = "\(project.name) (\(EditorTimecodeFormatter.compactDuration(ms: project.durationMs)))"
            let item = NSMenuItem(title: title, action: #selector(handleOpenRecent(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = project.path
            recentSubmenu.addItem(item)
        }
    }

    private static func makeStatusBarImage() -> NSImage? {
        KairoBrandAssets.statusBarLogoImage(size: LayoutTokens.MenuBar.iconSize)
    }

    @objc private func handleToggleToolbar() {
        visibilityState.toggle()
    }

    @objc private func handleOpenLibrary() {
        onOpenLibrary()
    }

    @objc private func handleOpenRecording() {
        onOpenRecording()
    }

    @objc private func handleOpenRecent(_ sender: NSMenuItem) {
        guard let path = sender.representedObject as? String else { return }
        onOpenRecentProject(path)
    }

    @objc private func handleOpenSettings() {
        onOpenSettings()
    }

    @objc private func handleShowTour() {
        onShowTour?()
    }

    @objc private func handleQuit() {
        onQuit()
    }
}
