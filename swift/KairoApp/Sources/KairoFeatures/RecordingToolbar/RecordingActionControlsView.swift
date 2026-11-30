import SwiftUI
import KairoDesignSystem

/// Secondary Close button followed by the primary Record / Stop action button.
struct RecordingActionControlsView: View {
    let isRecording: Bool
    let isStarting: Bool
    let onClose: () -> Void
    let onToggleRecording: () -> Void

    var body: some View {
        HStack(spacing: SpacingTokens.Stack.tight) {
            KairoButton(
                icon: .x,
                accessibilityLabel: "Close Toolbar",
                variant: .secondary,
                action: onClose
            )

            KairoButton(
                isRecording ? "Stop" : "Start Recording",
                icon: isRecording ? .stop : .record,
                variant: .primary,
                action: onToggleRecording
            )
            .disabled(isStarting)
        }
    }
}
