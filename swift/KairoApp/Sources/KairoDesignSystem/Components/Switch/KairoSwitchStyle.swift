import SwiftUI

/// Tokenized button-like toggle style for `KairoSwitch`.
/// - On state: `ColorTokens.primary` background with `ColorTokens.accentPrimary` text/icon.
/// - Off state: transparent background (subtle hover wash) with `ColorTokens.contentSecondary` text/icon.
public struct KairoSwitchStyle: ButtonStyle {
    public let isOn: Bool
    public let size: KairoButtonSize
    public let isIconOnly: Bool

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @State private var isHovered = false

    public init(
        isOn: Bool,
        size: KairoButtonSize = .regular,
        isIconOnly: Bool = false
    ) {
        self.isOn = isOn
        self.size = size
        self.isIconOnly = isIconOnly
    }

    private var foregroundColor: Color {
        if !isEnabled {
            return ColorTokens.contentDimmed
        }
        if isOn {
            return isHovered ? ColorTokens.accentSecondary : ColorTokens.accentPrimary
        }
        return isHovered ? ColorTokens.contentPrimary : ColorTokens.contentSecondary
    }

    private var backgroundColor: Color {
        if isOn {
            return ColorTokens.primary
        }
        return isHovered && isEnabled ? ColorTokens.hoverWash : .clear
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(size.font)
            .foregroundStyle(foregroundColor)
            .frame(
                minWidth: isIconOnly ? size.height : nil,
                maxWidth: isIconOnly ? size.height : nil,
                minHeight: size.height,
                maxHeight: size.height
            )
            .padding(.horizontal, isIconOnly ? 0 : size.horizontalPadding)
            .background(backgroundColor)
            .clipShape(.rect(cornerRadius: RadiusTokens.control))
            .overlay {
                if isOn {
                    RoundedRectangle(cornerRadius: RadiusTokens.control)
                        .strokeBorder(
                            differentiateWithoutColor ? ColorTokens.accentBorder : ColorTokens.borderSubtle,
                            lineWidth: SizeTokens.borderWidth
                        )
                }
            }
            .scaleEffect(configuration.isPressed && !reduceMotion ? MotionTokens.pressScale : 1.0)
            .opacity(isEnabled ? (configuration.isPressed && reduceMotion ? 0.82 : 1.0) : MotionTokens.disabledOpacity)
            .contentShape(.rect(cornerRadius: RadiusTokens.control))
            .onHover { hovering in
                isHovered = hovering
            }
            .animation(reduceMotion ? nil : MotionTokens.quickEase, value: isHovered)
            .animation(reduceMotion ? nil : MotionTokens.interactiveSpring, value: isOn)
            .animation(reduceMotion ? nil : MotionTokens.interactiveSpring, value: configuration.isPressed)
    }
}
