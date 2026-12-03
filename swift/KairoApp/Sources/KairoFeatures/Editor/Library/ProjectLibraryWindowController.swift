import AppKit
import SwiftUI
import KairoDesignSystem

/// Owns Kairo's standalone Project Library window (`NSWindow`).
@MainActor
public final class ProjectLibraryWindowController: NSObject, NSWindowDelegate {
    private let window: NSWindow
    private let model: ProjectLibraryModel

    public init(
        themeModel: ThemeSettingsModel,
        onOpenProject: @escaping (String) -> Void,
        onOpenFromDisk: @escaping () -> Void,
        onStartNewRecording: @escaping () -> Void
    ) {
        let model = ProjectLibraryModel()
        self.model = model

        let rect = NSRect(
            x: 0,
            y: 0,
            width: LayoutTokens.Editor.libraryDefaultWidth,
            height: LayoutTokens.Editor.libraryDefaultHeight
        )
        let window = NSWindow(
            contentRect: rect,
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Kairo Library"
        window.minSize = NSSize(
            width: LayoutTokens.Editor.libraryMinWidth,
            height: LayoutTokens.Editor.libraryMinHeight
        )
        window.isReleasedWhenClosed = false
        window.setFrameAutosaveName("KairoProjectLibraryWindow")

        let rootView = ProjectLibraryRootView(
            model: model,
            themeModel: themeModel,
            onOpenProject: onOpenProject,
            onOpenFromDisk: onOpenFromDisk,
            onStartNewRecording: onStartNewRecording
        )

        window.contentView = NSHostingView(rootView: rootView)
        self.window = window

        super.init()
        window.delegate = self
    }

    public func show() {
        model.refresh()
        if !window.isVisible {
            window.center()
        }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    public func refreshIfVisible() {
        if window.isVisible {
            model.refresh()
        }
    }
}

private struct ProjectLibraryRootView: View {
    let model: ProjectLibraryModel
    let themeModel: ThemeSettingsModel
    let onOpenProject: (String) -> Void
    let onOpenFromDisk: () -> Void
    let onStartNewRecording: () -> Void

    var body: some View {
        ProjectLibraryView(
            model: model,
            onOpenProject: onOpenProject,
            onOpenFromDisk: onOpenFromDisk,
            onStartNewRecording: onStartNewRecording
        )
        .kairoTranslucent(themeModel.isTranslucent)
        .kairoIconVariant(themeModel.iconVariant)
    }
}
