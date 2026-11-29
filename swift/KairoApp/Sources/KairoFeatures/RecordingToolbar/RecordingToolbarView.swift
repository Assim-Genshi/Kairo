import SwiftUI
import KairoDesignSystem

/// Floating bottom recording bar:
/// `[Source Tabs] | [Mic + System Audio] | [Close] [Record]`
public struct RecordingToolbarView: View {
    @Bindable var model: RecordingToolbarModel

    public init(model: RecordingToolbarModel) {
        self.model = model
    }

    public var body: some View {
        HStack(spacing: SpacingTokens.Stack.regular) {
            KairoDragHandle()

            KairoSegmentedTabs(
                selection: $model.sourceMode,
                options: CaptureSourceMode.segmentOptions
            )
            .disabled(model.isRecording)

            KairoToolbarDivider()

            RecordingAudioControlsView(
                isMicEnabled: $model.isMicEnabled,
                isSystemAudioEnabled: $model.isSystemAudioEnabled,
                isDisabled: model.isRecording
            )

            KairoToolbarDivider()

            RecordingActionControlsView(
                isRecording: model.isRecording,
                onClose: model.closeToolbar,
                onToggleRecording: model.toggleRecording
            )
        }
        .padding(SpacingTokens.Control.toolbarPadding)
        .background(ColorTokens.primary)
        .clipShape(.rect(cornerRadius: RadiusTokens.toolbar, style: .continuous))
        .kairoReflectionBorder(cornerRadius: RadiusTokens.toolbar)
        .shadow(
            color: ColorTokens.shadowToolbar,
            radius: ShadowTokens.toolbarBlur,
            y: ShadowTokens.toolbarOffsetY
        )
        .fixedSize()
        .padding(SpacingTokens.Screen.shadowCanvasPadding)
    }
}

#if DEBUG
#Preview("RecordingToolbarView") {
    RecordingToolbarView(model: RecordingToolbarModel(onClose: {}))
}
#endif
