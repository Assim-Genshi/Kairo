import SwiftUI
import KairoDesignSystem

/// Primary recording action button that morphs smoothly between "Start Recording" and "Stop"
/// using solid-color opacity crossfades (never `Color.clear` or disabled-opacity blinks).
struct RecordingPrimaryButton: View {
    let phase: RecordingToolbarPhase
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isStopPresentation: Bool {
        phase.showsRecordingControls
    }

    private var accessibilityTitle: String {
        isStopPresentation ? "Stop Recording" : "Start Recording"
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: SpacingTokens.Control.iconGap) {
                ZStack {
                    KairoIconView(.record, size: KairoButtonSize.regular.iconSize)
                        .opacity(isStopPresentation ? 0.0 : 1.0)
                        .scaleEffect(isStopPresentation ? 0.72 : 1.0)

                    KairoIconView(.stop, size: KairoButtonSize.regular.iconSize)
                        .opacity(isStopPresentation ? 1.0 : 0.0)
                        .scaleEffect(isStopPresentation ? 1.0 : 0.72)
                }

                ZStack {
                    if isStopPresentation {
                        Text("Stop")
                            .lineLimit(1)
                            .fixedSize()
                            .transition(.opacity.combined(with: .scale(scale: 0.92)))
                    } else {
                        Text("Start Recording")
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
    }
}
