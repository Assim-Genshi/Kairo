import AppKit
import SwiftUI
import KairoDesignSystem

/// Owns Kairo's standalone Project Library window (`NSWindow`) with the same
/// borderless transparent title bar, `Lights`-managed traffic lights, and translucent
/// dotted canvas style as the Editor window.
@MainActor
public final class ProjectLibraryWindowController: NSObject, NSWindowDelegate {
    private let window: NSWindow
    private let model: ProjectLibraryModel
    private let session: ProjectLibraryWindowSession

    public init(
        themeModel: ThemeSettingsModel,
        onOpenProject: @escaping (String) -> Void,
        onOpenFromDisk: @escaping () -> Void,
        onStartNewRecording: @escaping () -> Void
    ) {
        let model = ProjectLibraryModel()
        let session = ProjectLibraryWindowSession()
        self.model = model
        self.session = session

        let rect = NSRect(
            x: 0,
            y: 0,
            width: LayoutTokens.Editor.libraryDefaultWidth,
            height: LayoutTokens.Editor.libraryDefaultHeight
        )
        let window = NSWindow(
            contentRect: rect,
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Kairo Library"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.toolbar = nil
        window.isOpaque = true
        window.backgroundColor = NSColor(ColorTokens.editorStageBackground)
        window.minSize = NSSize(
            width: LayoutTokens.Editor.libraryMinWidth,
            height: LayoutTokens.Editor.libraryMinHeight
        )
        window.isReleasedWhenClosed = false
        window.setFrameAutosaveName("KairoProjectLibraryWindow")

        let rootView = ProjectLibraryRootView(
            model: model,
            session: session,
            themeModel: themeModel,
            onOpenProject: onOpenProject,
            onOpenFromDisk: onOpenFromDisk,
            onStartNewRecording: onStartNewRecording
        )

        let hostingView = NSHostingView(rootView: rootView)
        hostingView.sizingOptions = []
        window.contentView = hostingView
        self.window = window

        super.init()
        window.delegate = self
        Lights.keep(window)
    }

    public func show() {
        model.refresh()
        if !window.isVisible {
            window.center()
        }
        Lights.keep(window)
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        Lights.refresh(window)
    }

    public func refreshIfVisible() {
        if window.isVisible {
            model.refresh()
        }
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
    }
}

private struct ProjectLibraryRootView: View {
    let model: ProjectLibraryModel
    let session: ProjectLibraryWindowSession
    let themeModel: ThemeSettingsModel
    let onOpenProject: (String) -> Void
    let onOpenFromDisk: () -> Void
    let onStartNewRecording: () -> Void

    var body: some View {
        ProjectLibraryView(
            model: model,
            isFullScreen: session.isFullScreen,
            onOpenProject: onOpenProject,
            onOpenFromDisk: onOpenFromDisk,
            onStartNewRecording: onStartNewRecording
        )
        .ignoresSafeArea(.container, edges: .top)
        .kairoTranslucent(themeModel.isTranslucent)
        .kairoIconVariant(themeModel.iconVariant)
        .kairoCanvasDots(themeModel.showsCanvasDots)
    }
}
