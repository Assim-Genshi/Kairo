import SwiftUI

/// Tokenized button-like toggle style for `KairoSwitch`.
/// - On state: `ColorTokens.primary` background with `ColorTokens.accentPrimary` text/icon.
/// - Off state: no background (hover only changes text/icon color) with `ColorTokens.contentSecondary` text/icon.
/// Uses solid-color opacity transitions (`targetColor.opacity(isOn ? 1 : 0)`) — never `Color.clear` —
/// so color changes animate smoothly over 300ms with zero blinking.
public struct KairoSwitchStyle: ButtonStyle {
    public let isOn: Bool
    public let size: KairoButtonSize
    public let isIconOnly: Bool
    public let isEmbedded: Bool

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @State private var isHovered = false

    public init(
        isOn: Bool,
        size: KairoButtonSize = .regular,
        isIconOnly: Bool = false,
        isEmbedded: Bool = false
    ) {
        self.isOn = isOn
        self.size = size
        self.isIconOnly = isIconOnly
        self.isEmbedded = isEmbedded
    }

    private var cornerRadius: CGFloat {
        isEmbedded ? RadiusTokens.controlContainerItem : RadiusTokens.control
    }

    private var itemSide: CGFloat {
        isEmbedded ? LayoutTokens.Controls.embeddedItemHeight(for: size.height) : size.height
    }

    private var activeBorderTop: Color {
        differentiateWithoutColor ? ColorTokens.borderAccent : SolidStyleTokens.reflectionTop
    }

    private var activeBorderBottom: Color {
        differentiateWithoutColor ? ColorTokens.borderAccent : ColorTokens.borderPrimary
    }

    public func makeBody(configuration: Configuration) -> some View {
        ZStack {
            configuration.label
                .foregroundStyle(isEnabled ? ColorTokens.contentSecondary : ColorTokens.contentDimmed)
                .opacity(isEnabled && (isOn || isHovered) ? 0.0 : 1.0)
                .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isOn)
                .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)

            configuration.label
                .foregroundStyle(ColorTokens.contentPrimary)
                .opacity(isEnabled && !isOn && isHovered ? 1.0 : 0.0)
                .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
                .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isOn)

            configuration.label
                .foregroundStyle(ColorTokens.accentPrimary)
                .opacity(isEnabled && isOn && !isHovered ? 1.0 : 0.0)
                .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isOn)
                .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)

            configuration.label
                .foregroundStyle(ColorTokens.accentSecondary)
                .opacity(isEnabled && isOn && isHovered ? 1.0 : 0.0)
                .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
                .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isOn)
        }
        .font(size.font)
        .padding(.horizontal, isIconOnly ? 0 : size.horizontalPadding)
        .frame(
            minWidth: isIconOnly ? itemSide : nil,
            maxWidth: isIconOnly ? itemSide : nil,
            minHeight: isEmbedded ? nil : size.height,
            maxHeight: isEmbedded ? .infinity : size.height
        )
        .background {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(ColorTokens.primary.opacity(isOn ? 1.0 : 0.0))
                .kairoDepthShade(cornerRadius: cornerRadius, isVisible: isOn)
                .kairoReflectionBorder(
                    cornerRadius: cornerRadius,
                    top: activeBorderTop,
                    bottom: activeBorderBottom,
                    isVisible: isOn
                )
                .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isOn)
        }
        .shadow(
            color: ColorTokens.shadowControl.opacity(isOn ? 1.0 : 0.0),
            radius: ShadowTokens.controlBlur,
            y: ShadowTokens.controlOffsetY
        )
        .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isOn)
        .kairoPressFeedback(isPressed: configuration.isPressed)
        .contentShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        .onHover { hovering in
            isHovered = hovering
        }
    }
}
