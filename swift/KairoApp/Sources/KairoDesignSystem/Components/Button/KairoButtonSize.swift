import SwiftUI

/// Control size tiers shared across Kairo buttons, switches, and segmented tabs.
public enum KairoButtonSize: Hashable, Sendable {
    case regular
    case compact

    public var height: CGFloat {
        switch self {
        case .regular: SizeTokens.controlHeight
        case .compact: SizeTokens.controlHeightCompact
        }
    }

    public var horizontalPadding: CGFloat {
        switch self {
        case .regular: SpacingTokens.controlHorizontal
        case .compact: SpacingTokens.controlHorizontalCompact
        }
    }

    public var iconSize: CGFloat {
        switch self {
        case .regular: SizeTokens.iconMd
        case .compact: SizeTokens.iconSm
        }
    }

    public var font: Font {
        switch self {
        case .regular: TypographyTokens.controlLabel
        case .compact: TypographyTokens.controlLabelCompact
        }
    }
}
