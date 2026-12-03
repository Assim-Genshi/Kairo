import SwiftUI
import KairoDesignSystem

/// Primary recording action button that morphs smoothly between "Start Recording" and "Stop"
/// using solid-color opacity crossfades (never `Color.clear` or disabled-opacity blinks).
struct RecordingPrimaryButton: View {
    let phase: RecordingToolbarPhase
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let command = RecordingToolbarCatalog.command(for: .toggleRecording)

    private var isStopPresentation: Bool {
        phase.showsRecordingControls
    }

    private var accessibilityTitle: String {
        command.resolvedSubtitle(isActive: isStopPresentation)
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: SpacingTokens.Control.iconGap) {
                ZStack {
                    KairoIconView(command.icon, size: KairoButtonSize.regular.iconSize)
                        .opacity(isStopPresentation ? 0.0 : 1.0)
                        .scaleEffect(isStopPresentation ? 0.72 : 1.0)

                    KairoIconView(command.alternateIcon ?? .stop, size: KairoButtonSize.regular.iconSize)
                        .opacity(isStopPresentation ? 1.0 : 0.0)
                        .scaleEffect(isStopPresentation ? 1.0 : 0.72)
                }

                ZStack {
                    if isStopPresentation {
                        Text(command.resolvedTitle(isActive: true))
                            .lineLimit(1)
                            .fixedSize()
                            .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    } else {
                        Text(command.resolvedTitle(isActive: false))
                            .lineLimit(1)
                            .fixedSize()
                            .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    }
                }
                .clipped()
            }
        }
        .buttonStyle(KairoButtonStyle(variant: .primary, size: .regular, isIconOnly: false))
        .animation(reduceMotion ? nil : AnimationTokens.toolbarMorph, value: isStopPresentation)
        .allowsHitTesting(!phase.isStarting)
        .accessibilityLabel(accessibilityTitle)
        .kairoTooltip(for: command, isActive: isStopPresentation, edge: .top)
    }
}
