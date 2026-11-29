import SwiftUI
import KairoDesignSystem

/// Microphone and system audio toggle group sharing the exact outer height (`LayoutTokens.Controls`)
/// and concentric inner geometry of `KairoSegmentedTabs`.
struct RecordingAudioControlsView: View {
    @Binding var isMicEnabled: Bool
    @Binding var isSystemAudioEnabled: Bool
    let isDisabled: Bool

    var body: some View {
        HStack(spacing: SpacingTokens.Control.containerItemGap) {
            KairoSwitch(
                icon: .mic,
                offIcon: .micOff,
                accessibilityLabel: "Microphone",
                isOn: $isMicEnabled,
                isEmbedded: true
            )
            KairoSwitch(
                icon: .volume2,
                offIcon: .volumeX,
                accessibilityLabel: "System Audio",
                isOn: $isSystemAudioEnabled,
                isEmbedded: true
            )
        }
        .padding(SpacingTokens.Control.containerInset)
        .frame(height: LayoutTokens.Controls.regularHeight)
        .background(ColorTokens.secondary)
        .clipShape(.rect(cornerRadius: RadiusTokens.controlContainer, style: .continuous))
        .disabled(isDisabled)
    }
}
