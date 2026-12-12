import AppKit
import SwiftUI
import KairoDesignSystem

/// Owns the lifecycle and presentation of Kairo's settings window.
@MainActor
public final class SettingsPanelController {
    private let panel: SettingsPanel
    private let navigationModel = SettingsNavigationModel()
    private var hasPositioned = false

    private static let fixedContentSize = NSSize(
        width: LayoutTokens.SettingsPanel.sidebarWidth
            + BorderTokens.hairlineBorder
            + LayoutTokens.SettingsPanel.contentWidth,
        height: LayoutTokens.SettingsPanel.windowHeight
    )

    public init(
        themeModel: ThemeSettingsModel,
        updateModel: UpdateSettingsModel,
        onShowTour: (() -> Void)? = nil
    ) {
        let rootView = SettingsView(
            themeModel: themeModel,
            updateModel: updateModel,
            navigationModel: navigationModel,
            onShowTour: onShowTour
        )
        let hostingView = NSHostingView(rootView: rootView)
        hostingView.sizingOptions = []
        let panel = SettingsPanel(contentRect: NSRect(origin: .zero, size: Self.fixedContentSize))
        panel.contentView = hostingView
        panel.setContentSize(Self.fixedContentSize)
        self.panel = panel
        Lights.keep(panel)
    }

    public func show(tab: SettingsTab? = nil) {
        if let tab {
            navigationModel.selectedTab = tab
        }
        panel.setContentSize(Self.fixedContentSize)
        if !hasPositioned {
            panel.center()
            hasPositioned = true
        }
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        Lights.refresh(panel)
    }

    public func close() {
        panel.orderOut(nil)
    }
}
