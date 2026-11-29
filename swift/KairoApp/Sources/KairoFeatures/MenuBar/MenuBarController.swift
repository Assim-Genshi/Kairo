import AppKit
import KairoDesignSystem

/// Manages Kairo's system menu bar status item and dropdown actions.
@MainActor
public final class MenuBarController: NSObject, NSMenuDelegate {
    private let visibilityState: ToolbarVisibilityState
    private let onOpenSettings: () -> Void
    private let onQuit: () -> Void

    private let statusItem: NSStatusItem
    private let toggleToolbarItem: NSMenuItem
    private let settingsItem: NSMenuItem
    private let quitItem: NSMenuItem

    public init(
        visibilityState: ToolbarVisibilityState,
        onOpenSettings: @escaping () -> Void,
        onQuit: @escaping () -> Void
    ) {
        self.visibilityState = visibilityState
        self.onOpenSettings = onOpenSettings
        self.onQuit = onQuit

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        toggleToolbarItem = NSMenuItem(
            title: MenuBarOption.toggleToolbar.title(isToolbarVisible: visibilityState.isVisible),
            action: nil,
            keyEquivalent: MenuBarOption.toggleToolbar.keyEquivalent
        )
        settingsItem = NSMenuItem(
            title: MenuBarOption.settings.title(isToolbarVisible: visibilityState.isVisible),
            action: nil,
            keyEquivalent: MenuBarOption.settings.keyEquivalent
        )
        quitItem = NSMenuItem(
            title: MenuBarOption.quit.title(isToolbarVisible: visibilityState.isVisible),
            action: nil,
            keyEquivalent: MenuBarOption.quit.keyEquivalent
        )

        super.init()

        configureStatusButton()
        configureMenu()
    }

    public func menuNeedsUpdate(_ menu: NSMenu) {
        toggleToolbarItem.title = MenuBarOption.toggleToolbar.title(
            isToolbarVisible: visibilityState.isVisible
        )
    }

    private func configureStatusButton() {
        guard let button = statusItem.button else { return }

        if let templateImage = Self.makeStatusBarImage() {
            button.image = templateImage
        } else {
            button.title = MenuBarOption.statusTitle
        }
        button.toolTip = MenuBarOption.statusTitle
        button.setAccessibilityTitle(MenuBarOption.statusTitle)
    }

    private func configureMenu() {
        toggleToolbarItem.target = self
        toggleToolbarItem.action = #selector(handleToggleToolbar)

        settingsItem.target = self
        settingsItem.action = #selector(handleOpenSettings)

        quitItem.target = self
        quitItem.action = #selector(handleQuit)

        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(toggleToolbarItem)
        menu.addItem(.separator())
        menu.addItem(settingsItem)
        menu.addItem(.separator())
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private static func makeStatusBarImage() -> NSImage? {
        guard let cached = KairoIconCache.shared.image(for: MenuBarOption.statusIcon),
              let copy = cached.copy() as? NSImage
        else {
            return nil
        }
        copy.size = NSSize(
            width: LayoutTokens.MenuBar.iconSize,
            height: LayoutTokens.MenuBar.iconSize
        )
        copy.isTemplate = true
        return copy
    }

    @objc private func handleToggleToolbar() {
        visibilityState.toggle()
    }

    @objc private func handleOpenSettings() {
        onOpenSettings()
    }

    @objc private func handleQuit() {
        onQuit()
    }
}
