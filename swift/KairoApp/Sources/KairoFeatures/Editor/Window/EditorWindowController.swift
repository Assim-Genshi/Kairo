import AppKit
import SwiftUI
import KairoDesignSystem

/// Owns a single native macOS `NSWindow` hosting an open Kairo Editor session
/// with a custom transparent title bar and `Lights`-managed traffic light placement.
@MainActor
public final class EditorWindowController: NSObject, NSWindowDelegate {
    public private(set) var packagePath: String
    public var model: EditorModel { session.model }

    private static let minimumWindowSize = NSSize(
        width: LayoutTokens.Editor.windowMinWidth,
        height: LayoutTokens.Editor.windowMinHeight
    )

    private let window: NSWindow
    private let session: EditorWindowSession
    private let onClosed: (String) -> Void
    private let onLoadFailed: (String, Error) -> Void

    public init(
        packagePath: String,
        isFreshRecording: Bool,
        themeModel: ThemeSettingsModel,
        onSelectProject: @escaping (EditorWindowController, String) -> Void = { _, _ in },
        onOpenLibrary: @escaping () -> Void,
        onClosed: @escaping (String) -> Void,
        onLoadFailed: @escaping (String, Error) -> Void = { _, _ in }
    ) {
        weak var controllerRef: EditorWindowController?
        let model = EditorModel(
            openingAsync: packagePath,
            isFreshRecording: isFreshRecording,
            onLoadFailed: { error in
                controllerRef?.handleAsyncLoadFailure(error, for: packagePath)
            }
        )
        let session = EditorWindowSession(model: model)
        self.packagePath = packagePath
        self.session = session
        self.onClosed = onClosed
        self.onLoadFailed = onLoadFailed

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
        window.isReleasedWhenClosed = false
        window.setFrameAutosaveName("KairoEditorWindow")

        self.window = window

        super.init()
        controllerRef = self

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
        // Apply min sizes after installing NSHostingView (sizingOptions = [] resets window minSize to zero).
        window.contentMinSize = Self.minimumWindowSize
        window.minSize = Self.minimumWindowSize
        enforceMinimumWindowSize()
        Lights.keep(window)
    }

    public func show() {
        enforceMinimumWindowSize()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        Lights.refresh(window)
    }

    /// Replaces the currently loaded project inside this editor window and returns the previous canonical path.
    @discardableResult
    public func replaceProject(at newPath: String, isFreshRecording: Bool = false) -> String {
        let canonical = URL(fileURLWithPath: newPath).standardizedFileURL.path
        let previousPath = packagePath
        let previousModel = session.model

        previousModel.shutdown()
        let newModel = EditorModel(
            openingAsync: canonical,
            isFreshRecording: isFreshRecording,
            onLoadFailed: { [weak self] error in
                self?.handleAsyncLoadFailure(error, for: canonical)
            }
        )
        packagePath = canonical
        session.model = newModel
        window.title = newModel.windowTitle
        Lights.refresh(window)
        return previousPath
    }

    private func handleAsyncLoadFailure(_ error: Error, for failedPath: String) {
        guard packagePath == failedPath else { return }
        window.close()
        onLoadFailed(failedPath, error)
    }

    private func enforceMinimumWindowSize() {
        window.contentMinSize = Self.minimumWindowSize
        window.minSize = Self.minimumWindowSize
        var frame = window.frame
        let clampedWidth = max(frame.width, Self.minimumWindowSize.width)
        let clampedHeight = max(frame.height, Self.minimumWindowSize.height)
        if clampedWidth != frame.width || clampedHeight != frame.height {
            frame.origin.y -= (clampedHeight - frame.height)
            frame.size.width = clampedWidth
            frame.size.height = clampedHeight
            window.setFrame(frame, display: false)
        }
    }

    public func windowWillResize(_ sender: NSWindow, to frameSize: NSSize) -> NSSize {
        NSSize(
            width: max(frameSize.width, Self.minimumWindowSize.width),
            height: max(frameSize.height, Self.minimumWindowSize.height)
        )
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
        .id(ObjectIdentifier(session.model))
        .ignoresSafeArea(.container, edges: .top)
        .kairoTranslucent(themeModel.isTranslucent)
        .kairoIconVariant(themeModel.iconVariant)
        .kairoCanvasDots(themeModel.showsCanvasDots)
    }
}
