import SwiftUI
import KairoDesignSystem

/// Root 3-row Studio Editor layout:
/// - Row 1 (Top): Left Sidebar controls + Right live 60fps Metal preview canvas
/// - Row 2 (Middle): Video editor transport, editing, preset, and export toolbar
/// - Row 3 (Bottom): Synchronized multi-track timeline
public struct EditorWorkspaceView: View {
    @Bindable private var model: EditorModel
    private let onOpenLibrary: () -> Void

    public init(model: EditorModel, onOpenLibrary: @escaping () -> Void) {
        self.model = model
        self.onOpenLibrary = onOpenLibrary
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Row 1 (Top): Left Sidebar + Right Preview Stage
            HStack(spacing: 0) {
                EditorSidebarView(model: model)
                EditorPreviewPaneView(model: model)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Row 2 (Middle): Video Editor Toolbar
            EditorToolbarView(model: model, onOpenLibrary: onOpenLibrary)

            // Row 3 (Bottom): Multi-Track Timeline
            EditorTimelineView(model: model)
                .frame(height: LayoutTokens.Editor.timelineDefaultHeight)
        }
        .background(ColorTokens.primary)
        .sheet(isPresented: $model.showExportSheet) {
            EditorExportSheetView(model: model)
        }
        .background {
            keyboardShortcutBridges
        }
    }

    /// Hidden command-key shortcuts scoped to the active Editor window.
    private var keyboardShortcutBridges: some View {
        Group {
            Button("") { model.togglePlay() }
                .keyboardShortcut(.space, modifiers: [])

            Button("") { model.undo() }
                .keyboardShortcut("z", modifiers: .command)

            Button("") { model.redo() }
                .keyboardShortcut("z", modifiers: [.command, .shift])

            Button("") { model.saveNow() }
                .keyboardShortcut("s", modifiers: .command)

            Button("") {
                model.refreshExportEstimate()
                model.showExportSheet = true
            }
            .keyboardShortcut("e", modifiers: .command)

            Button("") { model.stepFrame(delta: -1) }
                .keyboardShortcut(.leftArrow, modifiers: [])

            Button("") { model.stepFrame(delta: 1) }
                .keyboardShortcut(.rightArrow, modifiers: [])

            Button("") { model.deleteSelection() }
                .keyboardShortcut(.delete, modifiers: [])

            Button("") {
                if model.isCropMode {
                    model.isCropMode = false
                } else {
                    model.selection = .none
                }
            }
            .keyboardShortcut(.escape, modifiers: [])
        }
        .frame(width: 0, height: 0)
        .opacity(0)
        .allowsHitTesting(false)
    }
}
