import SwiftUI

/// Visual style variants for `KairoButton`.
public enum KairoButtonVariant: Hashable, Sendable {
    /// Accent background (`ColorTokens.accentPrimary`) with `.white` text and icon.
    case primary
    /// Secondary surface (`ColorTokens.secondary`) with `ColorTokens.contentSecondary` text and icon.
    case secondary

    public var foregroundStyle: Color {
        switch self {
        case .primary: .white
        case .secondary: ColorTokens.contentSecondary
        }
    }

    public func backgroundStyle(isHovered: Bool) -> Color {
        switch self {
        case .primary:
            isHovered ? ColorTokens.accentSecondary : ColorTokens.accentPrimary
        case .secondary:
            isHovered ? ColorTokens.secondaryHover : ColorTokens.secondary
        }
    }
}
