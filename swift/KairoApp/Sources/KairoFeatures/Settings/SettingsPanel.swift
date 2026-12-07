import AppKit
import KairoDesignSystem

/// Borderless-titlebar Settings window styled with Kairo's adaptive secondary surface background
/// and positioned traffic lights managed by `Lights`.
final class SettingsPanel: NSWindow {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        title = SettingsCopy.windowTitle
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        toolbar = nil
        isOpaque = true
        isMovableByWindowBackground = true
        isReleasedWhenClosed = false
        backgroundColor = NSColor(ColorTokens.secondary)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func cancelOperation(_ sender: Any?) {
        orderOut(sender)
    }
}
