import SwiftUI
import KairoDesignSystem

/// Secondary Cancel button followed by the morphing primary Start Recording / Stop action button.
struct RecordingActionControlsView: View {
    let phase: RecordingToolbarPhase
    let onClose: () -> Void
    let onToggleRecording: () -> Void

    var body: some View {
        HStack(spacing: SpacingTokens.Stack.tight) {
            let cancelCommand = RecordingToolbarCatalog.command(for: .cancel)

            KairoButton(
                cancelCommand.title,
                variant: .secondary,
                action: onClose
            )
            .kairoTooltip(for: cancelCommand, edge: .top)

            RecordingPrimaryButton(
                phase: phase,
                action: onToggleRecording
            )
        }
    }
}
