import SwiftUI

/// Tokenized `ButtonStyle` for `KairoButton`.
public struct KairoButtonStyle: ButtonStyle {
    public let variant: KairoButtonVariant
    public let size: KairoButtonSize
    public let isIconOnly: Bool

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    public init(
        variant: KairoButtonVariant,
        size: KairoButtonSize = .regular,
        isIconOnly: Bool = false
    ) {
        self.variant = variant
        self.size = size
        self.isIconOnly = isIconOnly
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(size.font)
            .foregroundStyle(variant.foregroundStyle)
            .frame(
                minWidth: isIconOnly ? size.height : nil,
                maxWidth: isIconOnly ? size.height : nil,
                minHeight: size.height,
                maxHeight: size.height
            )
            .padding(.horizontal, isIconOnly ? 0 : size.horizontalPadding)
            .background(variant.backgroundStyle(isHovered: isHovered && isEnabled))
            .clipShape(.rect(cornerRadius: RadiusTokens.control))
            .overlay {
                if variant == .secondary {
                    RoundedRectangle(cornerRadius: RadiusTokens.control)
                        .strokeBorder(ColorTokens.borderSubtle, lineWidth: SizeTokens.borderWidth)
                }
            }
            .scaleEffect(configuration.isPressed && !reduceMotion ? MotionTokens.pressScale : 1.0)
            .opacity(isEnabled ? (configuration.isPressed && reduceMotion ? 0.82 : 1.0) : MotionTokens.disabledOpacity)
            .contentShape(.rect(cornerRadius: RadiusTokens.control))
            .onHover { hovering in
                isHovered = hovering
            }
            .animation(reduceMotion ? nil : MotionTokens.quickEase, value: isHovered)
            .animation(reduceMotion ? nil : MotionTokens.interactiveSpring, value: configuration.isPressed)
    }
}
