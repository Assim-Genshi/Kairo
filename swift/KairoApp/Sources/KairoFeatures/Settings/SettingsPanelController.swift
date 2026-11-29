import AppKit
import SwiftUI

/// Owns the lifecycle and presentation of Kairo's settings panel.
@MainActor
public final class SettingsPanelController {
    private let panel: SettingsPanel
    private var hasPositioned = false

    public init(themeModel: ThemeSettingsModel) {
        let hostingView = NSHostingView(rootView: SettingsView(themeModel: themeModel))
        let fittingSize = hostingView.fittingSize
        let panel = SettingsPanel(contentRect: NSRect(origin: .zero, size: fittingSize))
        panel.contentView = hostingView
        self.panel = panel
    }

    public func show() {
        updateSizeIfNeeded()
        if !hasPositioned {
            panel.center()
            hasPositioned = true
        }
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    public func close() {
        panel.orderOut(nil)
    }

    private func updateSizeIfNeeded() {
        guard let hostingView = panel.contentView else { return }
        let fittingSize = hostingView.fittingSize
        if fittingSize.width > 0, fittingSize.height > 0 {
            panel.setContentSize(fittingSize)
        }
    }
}
