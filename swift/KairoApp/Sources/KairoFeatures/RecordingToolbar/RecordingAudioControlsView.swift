import SwiftUI
import KairoDesignSystem

/// Microphone and system audio toggle group sharing the exact outer height (`LayoutTokens.Controls`)
/// and concentric inner geometry of `KairoSegmentedTabs`.
struct RecordingAudioControlsView: View {
    @Binding var isMicEnabled: Bool
    @Binding var isSystemAudioEnabled: Bool
    let isDisabled: Bool

    var body: some View {
        let micCommand = RecordingToolbarCatalog.command(for: .toggleMic)
        let systemAudioCommand = RecordingToolbarCatalog.command(for: .toggleSystemAudio)

        HStack(spacing: SpacingTokens.Control.containerItemGap) {
            KairoSwitch(
                iconOnlyCommand: micCommand,
                isOn: $isMicEnabled,
                isEmbedded: true,
                tooltipEdge: .top
            )
            KairoSwitch(
                iconOnlyCommand: systemAudioCommand,
                isOn: $isSystemAudioEnabled,
                isEmbedded: true,
                tooltipEdge: .top
            )
        }
        .padding(SpacingTokens.Control.containerInset)
        .frame(height: LayoutTokens.Controls.regularHeight)
        .background(ColorTokens.secondary)
        .clipShape(.rect(cornerRadius: RadiusTokens.controlContainer, style: .continuous))
        .disabled(isDisabled)
    }
}
