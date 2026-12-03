import SwiftUI

/// Tactile button style for `KairoMenuPill`, matching Kairo's clickable controls with
/// depth shading, reflection border, hover lift, control shadow, and press-scale feedback.
public struct KairoMenuPillButtonStyle: ButtonStyle {
    public let tone: KairoHintPillTone
    public let isVisible: Bool
    public let isHovered: Bool

    @Environment(\.kairoIsTranslucent) private var isTranslucent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    public init(
        tone: KairoHintPillTone = .neutral,
        isVisible: Bool = true,
        isHovered: Bool = false
    ) {
        self.tone = tone
        self.isVisible = isVisible
        self.isHovered = isHovered
    }

    public func makeBody(configuration: Configuration) -> some View {
        let cornerRadius = LayoutTokens.HintPill.cornerRadius

        KairoMaxWidthLayout(maxWidth: LayoutTokens.HintPill.maxWidth) {
            configuration.label
                .padding(.horizontal, LayoutTokens.HintPill.horizontalPadding)
                .padding(.vertical, LayoutTokens.HintPill.verticalPadding)
                .frame(minHeight: LayoutTokens.Controls.compactHeight)
                .background {
                    ZStack {
                        if isTranslucent && isVisible {
                            VisualEffectBackground(cornerRadius: cornerRadius)
                                .allowsHitTesting(false)
                                .transition(.opacity)
                        }

                        ColorTokens.primary
                            .opacity(isTranslucent ? TranslucentStyleTokens.tintValue : 1.0)

                        ColorTokens.hoverWash
                            .opacity(isHovered && isEnabled ? 1.0 : 0.0)
                    }
                    .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isTranslucent)
                    .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
                }
                .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
                .kairoDepthShade(cornerRadius: cornerRadius)
                .kairoReflectionBorder(
                    cornerRadius: cornerRadius,
                    top: SolidStyleTokens.reflectionTop,
                    bottom: tone.borderBottomColor
                )
                .shadow(
                    color: ColorTokens.shadowControl,
                    radius: ShadowTokens.controlBlur,
                    y: ShadowTokens.controlOffsetY
                )
                .kairoPressFeedback(isPressed: configuration.isPressed)
                .contentShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        }
    }
}
