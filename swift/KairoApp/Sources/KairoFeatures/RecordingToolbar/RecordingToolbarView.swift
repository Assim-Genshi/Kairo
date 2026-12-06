import SwiftUI
import KairoDesignSystem

/// Floating bottom recording bar.
/// - Idle:      `[Handle] [Source Tabs] | [Mic + System Audio] | [Cancel] [Start Recording]`
/// - Recording: `[Handle] [• 03:15 Timer] [Pause Switch] | [Cancel] [Stop]`
public struct RecordingToolbarView: View {
    @Bindable var model: RecordingToolbarModel

    @Environment(\.kairoIsTranslucent) private var isTranslucent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(model: RecordingToolbarModel) {
        self.model = model
    }

    private var showsRecordingControls: Bool {
        model.phase.showsRecordingControls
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

    private var idleConfigurationControls: some View {
        HStack(spacing: SpacingTokens.Stack.regular) {
            KairoSegmentedTabs(
                selection: $model.sourceMode,
                options: CaptureSourceMode.segmentOptions,
                onReselect: model.reselectMode
            )
            .disabled(!model.phase.isIdle)

            KairoToolbarDivider()

            RecordingAudioControlsView(
                isMicEnabled: $model.isMicEnabled,
                isSystemAudioEnabled: $model.isSystemAudioEnabled,
                isDisabled: !model.phase.isIdle
            )
        }
    }

    public var body: some View {
        VStack(alignment: .center, spacing: LayoutTokens.HintPill.toolbarGap) {
            RecordingTargetPillView(model: model)

            HStack(spacing: SpacingTokens.Stack.regular) {
                KairoDragHandle()

                ZStack {
                    if showsRecordingControls {
                        RecordingLiveControlsView(
                            phase: model.phase,
                            timerText: model.timerText,
                            onSetPaused: model.setPaused
                        )
                        .fixedSize()
                        .transition(.opacity.combined(with: .scale(scale: 0.94)))
                    } else {
                        idleConfigurationControls
                            .fixedSize()
                            .transition(.opacity.combined(with: .scale(scale: 0.94)))
                    }
                }
                .clipped()

                KairoToolbarDivider()

                RecordingActionControlsView(
                    phase: model.phase,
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
        .animation(reduceMotion ? nil : AnimationTokens.toolbarMorph, value: showsRecordingControls)
        .padding(SpacingTokens.Screen.shadowCanvasPadding)
        .onChange(of: model.sourceMode) { oldValue, newValue in
            model.modeChanged(from: oldValue, to: newValue)
        }
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("RecordingToolbarView") {
    RecordingToolbarView(model: RecordingToolbarModel(onClose: {}))
}
#endif
