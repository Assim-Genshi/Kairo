import SwiftUI

/// Tokenized metallic `ButtonStyle` (reflection border, depth shade / accent glow) for `KairoButton`.
public struct KairoButtonStyle: ButtonStyle {
    public let variant: KairoButtonVariant
    public let size: KairoButtonSize
    public let isIconOnly: Bool
    public let minWidth: CGFloat?

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    public init(
        variant: KairoButtonVariant,
        size: KairoButtonSize = .regular,
        isIconOnly: Bool = false,
        minWidth: CGFloat? = nil
    ) {
        self.variant = variant
        self.size = size
        self.isIconOnly = isIconOnly
        self.minWidth = minWidth
    }

    private var baseFill: Color {
        switch variant {
        case .primary: ColorTokens.accentPrimary
        case .secondary: ColorTokens.secondary
        }
    }

    private var hoverFill: Color {
        switch variant {
        case .primary: ColorTokens.accentSecondary
        case .secondary: ColorTokens.secondaryHover
        }
    }

    private var reflectionTop: Color {
        switch variant {
        case .primary: SolidStyleTokens.accentReflectionTop
        case .secondary: SolidStyleTokens.reflectionTop
        }
    }

    private var reflectionBottom: Color {
        switch variant {
        case .primary: SolidStyleTokens.accentReflectionBottom
        case .secondary: SolidStyleTokens.reflectionBottom
        }
    }

    public func makeBody(configuration: Configuration) -> some View {
        let iconWidth = minWidth ?? size.height
        configuration.label
            .font(size.font)
            .foregroundStyle(variant.foregroundStyle)
            .frame(
                minWidth: isIconOnly ? iconWidth : minWidth,
                maxWidth: isIconOnly ? iconWidth : nil,
                minHeight: size.height,
                maxHeight: size.height
            )
            .padding(.horizontal, isIconOnly ? 0 : size.horizontalPadding)
            .background {
                ZStack {
                    baseFill
                    hoverFill.opacity(isHovered && isEnabled ? 1.0 : 0.0)
                    if variant == .primary {
                        KairoAccentGlow()
                    }
                }
            }
            .clipShape(.rect(cornerRadius: RadiusTokens.control, style: .continuous))
            .kairoDepthShade(cornerRadius: RadiusTokens.control, isVisible: variant == .secondary)
            .kairoReflectionBorder(
                cornerRadius: RadiusTokens.control,
                top: reflectionTop,
                bottom: reflectionBottom
            )
            .shadow(
                color: ColorTokens.shadowControl.opacity(variant == .primary ? 1.0 : 0.0),
                radius: ShadowTokens.controlBlur,
                y: ShadowTokens.controlOffsetY
            )
            .kairoPressFeedback(isPressed: configuration.isPressed)
            .contentShape(.rect(cornerRadius: RadiusTokens.control, style: .continuous))
            .onHover { hovering in
                isHovered = hovering
            }
            .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
    }
}
