import SwiftUI
import KairoDesignSystem
import KairoKit

/// Root Studio Editor layout:
/// - Top: Transparent custom title bar (`EditorTitleBarView`) with Lights-managed traffic lights
/// - Row 1: Left Sidebar controls + Right live 60fps Metal preview canvas
/// - Row 2: Video editor transport, editing, and timeline zoom toolbar
/// - Row 3: Synchronized multi-track timeline
public struct EditorWorkspaceView: View {
    @Bindable private var model: EditorModel
    private let isFullScreen: Bool
    private let recentProjectsLoader: @Sendable (Int) -> [ProjectSummaryDto]
    private let onSelectProject: (String) -> Void
    private let onOpenLibrary: () -> Void

    public init(
        model: EditorModel,
        isFullScreen: Bool = false,
        recentProjectsLoader: @escaping @Sendable (Int) -> [ProjectSummaryDto] = EditorProjectSwitcherView.defaultRecentProjectsLoader,
        onSelectProject: @escaping (String) -> Void = { _ in },
        onOpenLibrary: @escaping () -> Void
    ) {
        self.model = model
        self.isFullScreen = isFullScreen
        self.recentProjectsLoader = recentProjectsLoader
        self.onSelectProject = onSelectProject
        self.onOpenLibrary = onOpenLibrary
    }

    public var body: some View {
        VStack(spacing: 0) {
            EditorTitleBarView(
                model: model,
                isFullScreen: isFullScreen,
                recentProjectsLoader: recentProjectsLoader,
                onSelectProject: onSelectProject,
                onOpenLibrary: onOpenLibrary
            )

            // Row 1 (Top): Left Sidebar + Right Preview Stage
            HStack(spacing: 0) {
                EditorSidebarView(model: model)
                EditorPreviewPaneView(model: model)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Row 2 (Middle): Video Editor Toolbar
            EditorToolbarView(model: model)

            // Row 3 (Bottom): Multi-Track Timeline
            EditorTimelineView(model: model)
                .frame(height: LayoutTokens.Editor.timelineDefaultHeight)
        }
        .background {
            KairoCanvasBackground()
        }
        .sheet(isPresented: $model.showExportSheet) {
            EditorExportSheetView(model: model)
        }
        .background {
            keyboardShortcutBridges
        }
        .overlay {
            KairoTooltipHostView()
        }
    }

    /// Hidden command-key shortcuts scoped to the active Editor window,
    /// sourced from `KairoCommandCatalog` and `KairoShortcuts`.
    private var keyboardShortcutBridges: some View {
        let shortcutCommands = KairoCommandCatalog
            .commands(inScope: .editor)
            .filter { $0.shortcutName != nil }

        return Group {
            ForEach(shortcutCommands) { command in
                Button("") {
                    KairoCommandDispatcher.shared.dispatch(command.id, editorModel: model)
                }
                .kairoKeyboardShortcut(for: command.shortcutName)
            }
        }
        .frame(width: 0, height: 0)
        .opacity(0)
        .allowsHitTesting(false)
    }
}
