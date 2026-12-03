import SwiftUI
import KairoDesignSystem

/// Row 2 (Middle) of the Editor Studio layout: editing actions, transport controls,
/// live timecode, and timeline zoom.
public struct EditorToolbarView: View {
    private let model: EditorModel

    public init(model: EditorModel) {
        self.model = model
    }

    public var body: some View {
        @Bindable var model = model
        let undoCommand = KairoCommandCatalog.command(for: .editorUndo)
        let redoCommand = KairoCommandCatalog.command(for: .editorRedo)
        let splitCommand = KairoCommandCatalog.command(for: .timelineSplitAtPlayhead)
        let addZoomCommand = KairoCommandCatalog.command(for: .timelineAddZoom)
        let addMaskCommand = KairoCommandCatalog.command(for: .timelineAddMask)
        let addLayoutCommand = KairoCommandCatalog.command(for: .timelineAddLayout)
        let deleteCommand = KairoCommandCatalog.command(for: .timelineDeleteSelection)
        let prevFrameCommand = KairoCommandCatalog.command(for: .playbackPreviousFrame)
        let playPauseCommand = KairoCommandCatalog.command(for: .playbackTogglePlay)
        let nextFrameCommand = KairoCommandCatalog.command(for: .playbackNextFrame)
        let loopCommand = KairoCommandCatalog.command(for: .playbackToggleLoop)

        HStack(spacing: SpacingTokens.sm) {
            // Left: Timecode, history & timeline creation actions
            HStack(spacing: SpacingTokens.xs) {
                HStack(spacing: SpacingTokens.xs) {
                    Text(EditorTimecodeFormatter.timecode(ms: model.playheadMs))
                        .foregroundStyle(ColorTokens.contentPrimary)
                    Text("/")
                        .foregroundStyle(ColorTokens.contentDimmed)
                    Text(EditorTimecodeFormatter.timecode(ms: model.durationMs))
                        .foregroundStyle(ColorTokens.contentSecondary)
                }
                .font(TypographyTokens.monoSmall)
                .padding(.horizontal, SpacingTokens.md)
                .frame(height: LayoutTokens.Controls.compactHeight)
                .background(ColorTokens.secondary)
                .clipShape(.rect(cornerRadius: RadiusTokens.control, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: RadiusTokens.control, style: .continuous)
                        .strokeBorder(ColorTokens.borderPrimary, lineWidth: BorderTokens.hairlineBorder)
                }

                KairoToolbarDivider()

                KairoButton(
                    iconOnlyCommand: undoCommand,
                    variant: .secondary,
                    size: .compact
                ) {
                    KairoCommandDispatcher.shared.dispatch(undoCommand.id, editorModel: model)
                }
                .disabled(!model.canUndo)
                .opacity(model.canUndo ? 1.0 : OpacityTokens.disabled)

                KairoButton(
                    iconOnlyCommand: redoCommand,
                    variant: .secondary,
                    size: .compact
                ) {
                    KairoCommandDispatcher.shared.dispatch(redoCommand.id, editorModel: model)
                }
                .disabled(!model.canRedo)
                .opacity(model.canRedo ? 1.0 : OpacityTokens.disabled)

                KairoToolbarDivider()

                KairoButton(command: splitCommand, variant: .secondary, size: .compact) {
                    KairoCommandDispatcher.shared.dispatch(splitCommand.id, editorModel: model)
                }

                KairoButton(command: addZoomCommand, variant: .secondary, size: .compact) {
                    KairoCommandDispatcher.shared.dispatch(addZoomCommand.id, editorModel: model)
                }

                KairoButton(command: addMaskCommand, variant: .secondary, size: .compact) {
                    KairoCommandDispatcher.shared.dispatch(addMaskCommand.id, editorModel: model)
                }

                if model.recording.hasCamera {
                    KairoButton(command: addLayoutCommand, variant: .secondary, size: .compact) {
                        KairoCommandDispatcher.shared.dispatch(addLayoutCommand.id, editorModel: model)
                    }
                }

                if !model.selection.isNone {
                    KairoButton(
                        iconOnlyCommand: deleteCommand,
                        variant: .secondary,
                        size: .compact
                    ) {
                        KairoCommandDispatcher.shared.dispatch(deleteCommand.id, editorModel: model)
                    }
                }
            }

            Spacer(minLength: SpacingTokens.sm)

            // Center: Playback transport & timecode
            HStack(spacing: SpacingTokens.xs) {
                KairoButton(
                    iconOnlyCommand: prevFrameCommand,
                    variant: .secondary,
                    size: .compact
                ) {
                    KairoCommandDispatcher.shared.dispatch(prevFrameCommand.id, editorModel: model)
                }

                KairoButton(
                    iconOnlyCommand: playPauseCommand,
                    isActive: model.isPlaying,
                    variant: .primary,
                    size: .compact,
                    minWidth: LayoutTokens.Editor.playButtonWidth
                ) {
                    KairoCommandDispatcher.shared.dispatch(playPauseCommand.id, editorModel: model)
                }

                KairoButton(
                    iconOnlyCommand: nextFrameCommand,
                    variant: .secondary,
                    size: .compact
                ) {
                    KairoCommandDispatcher.shared.dispatch(nextFrameCommand.id, editorModel: model)
                }

                KairoSwitch(
                    iconOnlyCommand: loopCommand,
                    isOn: Binding(
                        get: { model.isLooping },
                        set: { _ in KairoCommandDispatcher.shared.dispatch(loopCommand.id, editorModel: model) }
                    ),
                    size: .compact
                )
            }

            Spacer(minLength: SpacingTokens.sm)

            // Right: Timeline zoom
            HStack(spacing: SpacingTokens.xs) {
                KairoIconView(.zoomOut, size: LayoutTokens.Controls.compactIconSize)
                    .foregroundStyle(ColorTokens.contentSecondary)

                KairoSlider(
                    "Timeline Zoom",
                    value: $model.timelineZoom,
                    in: 1.0...8.0,
                    defaultValue: 1.0,
                    size: .compact,
                    showsHeader: false,
                    format: { String(format: "%.0f%%", $0 * 100) }
                )
                .frame(width: LayoutTokens.Editor.toolbarZoomSliderWidth)

                KairoIconView(.zoomIn, size: LayoutTokens.Controls.compactIconSize)
                    .foregroundStyle(ColorTokens.contentSecondary)
            }
        }
        .padding(.horizontal, SpacingTokens.md)
        .frame(height: LayoutTokens.Editor.toolbarHeight)
    }
}
