import SwiftUI
import KairoDesignSystem

/// Live recording controls pairing `KairoRecordingTimer` with an embedded 1:1 Pause / Resume `KairoSwitch`.
struct RecordingLiveControlsView: View {
    let phase: RecordingToolbarPhase
    let timerText: String
    let onSetPaused: (Bool) -> Void

    private var pauseBinding: Binding<Bool> {
        Binding(
            get: { phase.isPaused },
            set: { onSetPaused($0) }
        )
    }

    var body: some View {
        let pauseCommand = RecordingToolbarCatalog.command(for: .togglePause)

        HStack(spacing: SpacingTokens.Stack.tight) {
            KairoRecordingTimer(
                timerText,
                isBlinking: phase.isIndicatorBlinking,
                isPaused: phase.isPaused
            )

            HStack(spacing: SpacingTokens.Control.containerItemGap) {
                KairoSwitch(
                    icon: pauseCommand.alternateIcon ?? .play,
                    offIcon: pauseCommand.icon,
                    accessibilityLabel: pauseCommand.resolvedTitle(isActive: phase.isPaused),
                    isOn: pauseBinding,
                    isEmbedded: true
                )
                .kairoTooltip(for: pauseCommand, isActive: phase.isPaused, edge: .top)
            }
            .padding(SpacingTokens.Control.containerInset)
            .frame(height: LayoutTokens.Controls.regularHeight)
            .background(ColorTokens.secondary)
            .clipShape(.rect(cornerRadius: RadiusTokens.controlContainer, style: .continuous))
            .allowsHitTesting(phase.canTogglePause)
            .disabled(phase.isCountdown)
        }
    }
}
