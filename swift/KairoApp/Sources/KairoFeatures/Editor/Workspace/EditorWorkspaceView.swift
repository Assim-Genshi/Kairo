import SwiftUI
import KairoDesignSystem
import KairoKit

/// Root Studio Editor layout:
/// - Top: Transparent custom title bar (`EditorTitleBarView`) with Lights-managed traffic lights
/// - Row 1: Unified Left Sidebar island + Right Preview Column (`EditorPreviewPaneView` + `EditorToolbarView`)
/// - Row 2: Vertical editing tools column + Synchronized multi-track timeline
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

            // Row 1 (Top): Left Sidebar + Right Preview Column (Preview + Toolbar)
            HStack(spacing: 0) {
                EditorSidebarView(model: model)

                VStack(spacing: 0) {
                    EditorPreviewPaneView(model: model)
                    EditorToolbarView(model: model)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Row 2 (Bottom): Vertical Editing Tools + Multi-Track Timeline
            EditorTimelineView(model: model)
                .frame(height: LayoutTokens.Editor.timelineDefaultHeight)
        }
        .background {
            KairoCanvasBackground()
        }
        .sheet(isPresented: $model.showExportSheet) {
            EditorExportSheetView(model: model)
        }
        .sheet(isPresented: $model.isCropMode) {
            EditorCropSheetView(model: model)
        }
        .background {
            EditorShortcutBridgesView(model: model)
        }
        .overlay {
            EditorCommandBarHostView(model: model)
        }
        .overlay {
            KairoTooltipHostView()
        }
    }
}
