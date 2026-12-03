import SwiftUI
import KairoDesignSystem

/// Secondary Cancel button followed by the morphing primary Start Recording / Stop action button.
struct RecordingActionControlsView: View {
    let phase: RecordingToolbarPhase
    let onClose: () -> Void
    let onToggleRecording: () -> Void

    var body: some View {
        HStack(spacing: SpacingTokens.Stack.tight) {
            KairoButton(
                "Cancel",
                variant: .secondary,
                action: onClose
            )

            RecordingPrimaryButton(
                phase: phase,
                action: onToggleRecording
            )
        }
    }
}
