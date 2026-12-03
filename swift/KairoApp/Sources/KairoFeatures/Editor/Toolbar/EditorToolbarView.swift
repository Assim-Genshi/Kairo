import SwiftUI
import KairoDesignSystem

/// Row 2 (Middle) of the 3-row Editor Studio layout: editing actions, transport controls,
/// live timecode, timeline zoom, presets menu, and primary Export trigger.
public struct EditorToolbarView: View {
    private let model: EditorModel
    private let onOpenLibrary: () -> Void

    public init(model: EditorModel, onOpenLibrary: @escaping () -> Void) {
        self.model = model
        self.onOpenLibrary = onOpenLibrary
    }

    public var body: some View {
        HStack(spacing: SpacingTokens.sm) {
            // Left: Library, history & timeline creation actions
            HStack(spacing: SpacingTokens.xs) {
                KairoButton(
                    icon: .folderOpen,
                    accessibilityLabel: "Open Library",
                    variant: .secondary,
                    size: .compact
                ) {
                    onOpenLibrary()
                }
                .help("Open Project Library (⌘L)")

                KairoToolbarDivider()

                KairoButton(
                    icon: .undo,
                    accessibilityLabel: "Undo",
                    variant: .secondary,
                    size: .compact
                ) {
                    model.undo()
                }
                .disabled(!model.canUndo)
                .opacity(model.canUndo ? 1.0 : OpacityTokens.disabled)
                .help("Undo (⌘Z)")

                KairoButton(
                    icon: .redo,
                    accessibilityLabel: "Redo",
                    variant: .secondary,
                    size: .compact
                ) {
                    model.redo()
                }
                .disabled(!model.canRedo)
                .opacity(model.canRedo ? 1.0 : OpacityTokens.disabled)
                .help("Redo (⇧⌘Z)")

                KairoToolbarDivider()

                KairoButton("Split", icon: .scissors, variant: .secondary, size: .compact) {
                    model.splitAtPlayhead()
                }
                .help("Split clip at playhead")

                KairoButton("Zoom", icon: .zoomIn, variant: .secondary, size: .compact) {
                    model.addZoomAtPlayhead()
                }
                .help("Add zoom at playhead")

                KairoButton("Mask", icon: .eyeOff, variant: .secondary, size: .compact) {
                    model.addMaskAtPlayhead()
                }
                .help("Add privacy mask at playhead")

                if model.recording.hasCamera {
                    KairoButton("Layout", icon: .layoutPanelLeft, variant: .secondary, size: .compact) {
                        model.addLayoutAtPlayhead()
                    }
                    .help("Add camera layout override")
                }

                if !model.selection.isNone {
                    KairoButton(
                        icon: .trash,
                        accessibilityLabel: "Delete Selection",
                        variant: .secondary,
                        size: .compact
                    ) {
                        model.deleteSelection()
                    }
                    .help("Delete selected item")
                }
            }

            Spacer(minLength: SpacingTokens.sm)

            // Center: Playback transport & timecode
            HStack(spacing: SpacingTokens.xs) {
                KairoButton(
                    icon: .chevronLeft,
                    accessibilityLabel: "Previous Frame",
                    variant: .secondary,
                    size: .compact
                ) {
                    model.stepFrame(delta: -1)
                }
                .help("Previous frame (←)")

                KairoButton(
                    icon: model.isPlaying ? .pause : .play,
                    accessibilityLabel: model.isPlaying ? "Pause" : "Play",
                    variant: .primary,
                    size: .compact
                ) {
                    model.togglePlay()
                }
                .help("Play / Pause (Space)")

                KairoButton(
                    icon: .chevronRight,
                    accessibilityLabel: "Next Frame",
                    variant: .secondary,
                    size: .compact
                ) {
                    model.stepFrame(delta: 1)
                }
                .help("Next frame (→)")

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

                KairoSwitch(
                    icon: .repeat,
                    accessibilityLabel: "Loop Playback",
                    isOn: Binding(
                        get: { model.isLooping },
                        set: { _ in model.toggleLoop() }
                    ),
                    size: .compact
                )
                .help("Loop playback")
            }

            Spacer(minLength: SpacingTokens.sm)

            // Right: Timeline zoom, presets & export
            HStack(spacing: SpacingTokens.xs) {
                KairoButton(
                    icon: .zoomOut,
                    accessibilityLabel: "Zoom Out Timeline",
                    variant: .secondary,
                    size: .compact
                ) {
                    model.timelineZoom = max(1.0, model.timelineZoom / 1.35)
                }
                .disabled(model.timelineZoom <= 1.01)
                .opacity(model.timelineZoom <= 1.01 ? OpacityTokens.disabled : 1.0)
                .help("Zoom out timeline")

                Text(String(format: "%.0f%%", model.timelineZoom * 100))
                    .font(TypographyTokens.monoSmall)
                    .foregroundStyle(ColorTokens.contentSecondary)
                    .frame(minWidth: 38)

                KairoButton(
                    icon: .zoomIn,
                    accessibilityLabel: "Zoom In Timeline",
                    variant: .secondary,
                    size: .compact
                ) {
                    model.timelineZoom = min(8.0, model.timelineZoom * 1.35)
                }
                .disabled(model.timelineZoom >= 7.99)
                .opacity(model.timelineZoom >= 7.99 ? OpacityTokens.disabled : 1.0)
                .help("Zoom in timeline")

                KairoToolbarDivider()

                EditorPresetsMenuView(model: model)

                KairoButton(
                    model.exportState.isExporting
                        ? String(format: "%.0f%%", model.exportState.progress * 100)
                        : "Export",
                    icon: .download,
                    variant: .primary,
                    size: .compact
                ) {
                    model.refreshExportEstimate()
                    model.showExportSheet = true
                }
                .help("Export video or GIF (⌘E)")
            }
        }
        .padding(.horizontal, SpacingTokens.md)
        .frame(height: LayoutTokens.Editor.toolbarHeight)
        .background(ColorTokens.primary)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(ColorTokens.borderPrimary)
                .frame(height: BorderTokens.hairlineBorder)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ColorTokens.borderPrimary)
                .frame(height: BorderTokens.hairlineBorder)
        }
    }
}
