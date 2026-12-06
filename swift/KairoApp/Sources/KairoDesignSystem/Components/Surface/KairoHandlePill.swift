import SwiftUI

/// Shared 4pt pill indicator used inside `KairoSlider` and `KairoToggleRow` handles.
/// Crossfades solid colors via opacity (never interpolating through `Color.clear`).
public struct KairoHandlePill: View {
    private let height: CGFloat
    private let isActive: Bool
    private let isHighlighted: Bool
    private let isPressed: Bool

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        height: CGFloat,
        isActive: Bool = true,
        isHighlighted: Bool = false,
        isPressed: Bool = false
    ) {
        self.height = height
        self.isActive = isActive
        self.isHighlighted = isHighlighted
        self.isPressed = isPressed
    }

    public var body: some View {
        ZStack {
            Capsule(style: .continuous)
                .fill(ColorTokens.contentDimmed)
                .opacity(!isActive && !(isHighlighted && isEnabled) ? 1.0 : 0.0)

            Capsule(style: .continuous)
                .fill(ColorTokens.contentSecondary)
                .opacity(!isActive && isHighlighted && isEnabled ? 1.0 : 0.0)

            Capsule(style: .continuous)
                .fill(ColorTokens.accentPrimary)
                .opacity(isActive && !(isHighlighted && isEnabled) ? 1.0 : 0.0)

            Capsule(style: .continuous)
                .fill(ColorTokens.accentSecondary)
                .opacity(isActive && isHighlighted && isEnabled ? 1.0 : 0.0)
        }
        .frame(width: LayoutTokens.HandlePill.width, height: height)
        .overlay {
            ZStack {
                Capsule(style: .continuous)
                    .strokeBorder(
                        SolidStyleTokens.reflectionGradient(
                            top: SolidStyleTokens.reflectionTop,
                            bottom: ColorTokens.borderPrimary
                        ),
                        lineWidth: BorderTokens.hairlineBorder
                    )
                    .opacity(isActive ? 0.0 : 1.0)

                Capsule(style: .continuous)
                    .strokeBorder(
                        SolidStyleTokens.reflectionGradient(
                            top: SolidStyleTokens.accentReflectionTop,
                            bottom: SolidStyleTokens.accentReflectionBottom
                        ),
                        lineWidth: BorderTokens.hairlineBorder
                    )
                    .opacity(isActive ? 1.0 : 0.0)
            }
        }
        .shadow(
            color: ColorTokens.shadowControl,
            radius: ShadowTokens.controlBlur * 0.5,
            x: -ShadowTokens.controlOffsetY * 0.5,
            y: ShadowTokens.controlOffsetY * 0.5
        )
        .scaleEffect(y: isPressed && !reduceMotion ? 1.06 : 1.0)
        .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isActive)
        .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHighlighted)
        .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isPressed)
        .accessibilityHidden(true)
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoHandlePill") {
    HStack(spacing: SpacingTokens.lg) {
        KairoHandlePill(height: 18, isActive: false, isHighlighted: false)
        KairoHandlePill(height: 18, isActive: false, isHighlighted: true)
        KairoHandlePill(height: 18, isActive: true, isHighlighted: false)
        KairoHandlePill(height: 18, isActive: true, isHighlighted: true)
    }
    .padding(SpacingTokens.xl)
    .background(ColorTokens.primary)
}
#endif
