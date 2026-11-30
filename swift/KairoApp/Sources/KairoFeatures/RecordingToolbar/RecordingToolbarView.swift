import SwiftUI
import KairoDesignSystem

/// Floating bottom recording bar:
/// `[Handle] [Source Tabs] | [Mic + System Audio] | [Close] [Start Recording]`
public struct RecordingToolbarView: View {
    @Bindable var model: RecordingToolbarModel

    @Environment(\.kairoIsTranslucent) private var isTranslucent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(model: RecordingToolbarModel) {
        self.model = model
    }

    private var toolbarOuterShadow: some View {
        RoundedRectangle(cornerRadius: RadiusTokens.toolbar, style: .continuous)
            .fill(Color.black)
            .shadow(
                color: ColorTokens.shadowToolbar,
                radius: ShadowTokens.toolbarBlur,
                y: ShadowTokens.toolbarOffsetY
            )
            .overlay {
                RoundedRectangle(cornerRadius: RadiusTokens.toolbar, style: .continuous)
                    .blendMode(.destinationOut)
            }
            .compositingGroup()
            .allowsHitTesting(false)
    }

    public var body: some View {
        VStack(spacing: LayoutTokens.HintPill.toolbarGap) {
            RecordingTargetPillView(model: model)

            HStack(spacing: SpacingTokens.Stack.regular) {
                KairoDragHandle()

                KairoSegmentedTabs(
                    selection: $model.sourceMode,
                    options: CaptureSourceMode.segmentOptions,
                    onReselect: model.reselectMode
                )
                .disabled(model.isRecording || model.isStarting)

                KairoToolbarDivider()

                RecordingAudioControlsView(
                    isMicEnabled: $model.isMicEnabled,
                    isSystemAudioEnabled: $model.isSystemAudioEnabled,
                    isDisabled: model.isRecording || model.isStarting
                )

                KairoToolbarDivider()

                RecordingActionControlsView(
                    isRecording: model.isRecording,
                    isStarting: model.isStarting,
                    onClose: model.closeToolbar,
                    onToggleRecording: model.toggleRecording
                )
            }
            .padding(SpacingTokens.Control.toolbarPadding)
            .background {
                ZStack {
                    if isTranslucent {
                        VisualEffectBackground(cornerRadius: RadiusTokens.toolbar)
                            .allowsHitTesting(false)
                            .transition(.opacity)
                    }

                    ColorTokens.primary
                        .opacity(isTranslucent ? TranslucentStyleTokens.tintValue : 1.0)
                }
                .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isTranslucent)
            }
            .clipShape(.rect(cornerRadius: RadiusTokens.toolbar, style: .continuous))
            .kairoReflectionBorder(cornerRadius: RadiusTokens.toolbar)
            .background { toolbarOuterShadow }
        }
        .fixedSize()
        .padding(SpacingTokens.Screen.shadowCanvasPadding)
        .onChange(of: model.sourceMode) { oldValue, newValue in
            model.modeChanged(from: oldValue, to: newValue)
        }
    }
}

#if DEBUG
#Preview("RecordingToolbarView") {
    RecordingToolbarView(model: RecordingToolbarModel(onClose: {}))
}
#endif
