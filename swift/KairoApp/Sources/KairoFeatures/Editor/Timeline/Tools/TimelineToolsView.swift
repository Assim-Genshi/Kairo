import SwiftUI
import KairoDesignSystem

/// Vertical editing tools rail nested inside the left side of the unified timeline floating island.
public struct TimelineToolsView: View {
    private let model: EditorModel

    public init(model: EditorModel) {
        self.model = model
    }

    public var body: some View {
        let splitCommand = KairoCommandCatalog.command(for: .timelineSplitAtPlayhead)
        let addZoomCommand = KairoCommandCatalog.command(for: .timelineAddZoom)
        let addMaskCommand = KairoCommandCatalog.command(for: .timelineAddMask)
        let addLayoutCommand = KairoCommandCatalog.command(for: .timelineAddLayout)

        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: LayoutTokens.Editor.timelineToolsSpacing) {
                KairoButton(iconOnlyCommand: splitCommand, variant: .secondary, size: .compact) {
                    KairoCommandDispatcher.shared.dispatch(splitCommand.id, editorModel: model)
                }

                KairoButton(iconOnlyCommand: addZoomCommand, variant: .secondary, size: .compact) {
                    KairoCommandDispatcher.shared.dispatch(addZoomCommand.id, editorModel: model)
                }

                KairoButton(iconOnlyCommand: addMaskCommand, variant: .secondary, size: .compact) {
                    KairoCommandDispatcher.shared.dispatch(addMaskCommand.id, editorModel: model)
                }

                if model.recording.hasCamera {
                    KairoButton(iconOnlyCommand: addLayoutCommand, variant: .secondary, size: .compact) {
                        KairoCommandDispatcher.shared.dispatch(addLayoutCommand.id, editorModel: model)
                    }
                }
            }
            .padding(LayoutTokens.Editor.timelineToolsPadding)
        }
        .frame(width: LayoutTokens.Editor.timelineToolsWidth)
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
