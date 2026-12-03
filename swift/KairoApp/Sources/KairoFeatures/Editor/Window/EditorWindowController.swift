import AppKit
import SwiftUI
import KairoDesignSystem

/// Owns a single native macOS `NSWindow` hosting an open Kairo Editor session.
@MainActor
public final class EditorWindowController: NSObject, NSWindowDelegate {
    public let packagePath: String
    public let model: EditorModel

    private let window: NSWindow
    private let onClosed: (String) -> Void

    public init(
        packagePath: String,
        isFreshRecording: Bool,
        themeModel: ThemeSettingsModel,
        onOpenLibrary: @escaping () -> Void,
        onClosed: @escaping (String) -> Void
    ) throws {
        let model = try EditorModel(packagePath: packagePath, isFreshRecording: isFreshRecording)
        self.packagePath = packagePath
        self.model = model
        self.onClosed = onClosed

        let rect = NSRect(
            x: 0,
            y: 0,
            width: LayoutTokens.Editor.windowDefaultWidth,
            height: LayoutTokens.Editor.windowDefaultHeight
        )
        let window = NSWindow(
            contentRect: rect,
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = model.windowTitle
        window.minSize = NSSize(
            width: LayoutTokens.Editor.windowMinWidth,
            height: LayoutTokens.Editor.windowMinHeight
        )
        window.isReleasedWhenClosed = false
        window.titlebarAppearsTransparent = false
        window.setFrameAutosaveName("KairoEditorWindow")

        let rootView = EditorWorkspaceRootView(
            model: model,
            themeModel: themeModel,
            onOpenLibrary: onOpenLibrary
        )

        window.contentView = NSHostingView(rootView: rootView)
        self.window = window

        super.init()
        window.delegate = self
    }

    public func show() {
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    public func windowWillClose(_ notification: Notification) {
        model.shutdown()
        onClosed(packagePath)
    }
}

private struct EditorWorkspaceRootView: View {
    let model: EditorModel
    let themeModel: ThemeSettingsModel
    let onOpenLibrary: () -> Void

    var body: some View {
        EditorWorkspaceView(
            model: model,
            onOpenLibrary: onOpenLibrary
        )
        .kairoTranslucent(themeModel.isTranslucent)
        .kairoIconVariant(themeModel.iconVariant)
    }
}
