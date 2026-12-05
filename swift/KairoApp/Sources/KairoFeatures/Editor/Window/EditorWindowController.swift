import AppKit
import SwiftUI
import KairoDesignSystem

/// Owns a single native macOS `NSWindow` hosting an open Kairo Editor session
/// with a custom transparent title bar and `Lights`-managed traffic light placement.
@MainActor
public final class EditorWindowController: NSObject, NSWindowDelegate {
    public private(set) var packagePath: String
    public var model: EditorModel { session.model }

    private let window: NSWindow
    private let session: EditorWindowSession
    private let onClosed: (String) -> Void

    public init(
        packagePath: String,
        isFreshRecording: Bool,
        themeModel: ThemeSettingsModel,
        onSelectProject: @escaping (EditorWindowController, String) -> Void = { _, _ in },
        onOpenLibrary: @escaping () -> Void,
        onClosed: @escaping (String) -> Void
    ) throws {
        let model = try EditorModel(packagePath: packagePath, isFreshRecording: isFreshRecording)
        let session = EditorWindowSession(model: model)
        self.packagePath = packagePath
        self.session = session
        self.onClosed = onClosed

        let rect = NSRect(
            x: 0,
            y: 0,
            width: LayoutTokens.Editor.windowDefaultWidth,
            height: LayoutTokens.Editor.windowDefaultHeight
        )
        let window = NSWindow(
            contentRect: rect,
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = model.windowTitle
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.toolbar = nil
        window.isOpaque = true
        window.backgroundColor = NSColor(ColorTokens.editorStageBackground)
        window.minSize = NSSize(
            width: LayoutTokens.Editor.windowMinWidth,
            height: LayoutTokens.Editor.windowMinHeight
        )
        window.isReleasedWhenClosed = false
        window.setFrameAutosaveName("KairoEditorWindow")

        self.window = window

        super.init()

        window.delegate = self

        let rootView = EditorWorkspaceRootView(
            session: session,
            themeModel: themeModel,
            onSelectProject: { [weak self] targetPath in
                guard let self else { return }
                onSelectProject(self, targetPath)
            },
            onOpenLibrary: onOpenLibrary
        )
        let hostingView = NSHostingView(rootView: rootView)
        hostingView.sizingOptions = []
        window.contentView = hostingView
        Lights.keep(window)
    }

    public func show() {
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        Lights.refresh(window)
    }

    /// Replaces the currently loaded project inside this editor window and returns the previous canonical path.
    @discardableResult
    public func replaceProject(at newPath: String, isFreshRecording: Bool = false) throws -> String {
        let canonical = URL(fileURLWithPath: newPath).standardizedFileURL.path
        let newModel = try EditorModel(packagePath: canonical, isFreshRecording: isFreshRecording)
        let previousPath = packagePath
        let previousModel = session.model

        previousModel.shutdown()
        packagePath = canonical
        session.model = newModel
        window.title = newModel.windowTitle
        Lights.refresh(window)
        return previousPath
    }

    public func windowWillEnterFullScreen(_ notification: Notification) {
        session.isFullScreen = true
    }

    public func windowDidEnterFullScreen(_ notification: Notification) {
        session.isFullScreen = true
    }

    public func windowWillExitFullScreen(_ notification: Notification) {
        session.isFullScreen = false
    }

    public func windowDidExitFullScreen(_ notification: Notification) {
        session.isFullScreen = false
        Lights.refresh(window)
    }

    public func windowWillClose(_ notification: Notification) {
        Lights.release(window)
        session.model.shutdown()
        onClosed(packagePath)
    }
}

private struct EditorWorkspaceRootView: View {
    let session: EditorWindowSession
    let themeModel: ThemeSettingsModel
    let onSelectProject: (String) -> Void
    let onOpenLibrary: () -> Void

    var body: some View {
        EditorWorkspaceView(
            model: session.model,
            isFullScreen: session.isFullScreen,
            onSelectProject: onSelectProject,
            onOpenLibrary: onOpenLibrary
        )
        .id(session.model.surfaceId)
        .ignoresSafeArea(.container, edges: .top)
        .kairoTranslucent(themeModel.isTranslucent)
        .kairoIconVariant(themeModel.iconVariant)
        .kairoCanvasDots(themeModel.showsCanvasDots)
    }
}
