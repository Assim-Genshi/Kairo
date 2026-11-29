import SwiftUI

/// Control size tiers mapped directly to `LayoutTokens.Controls`.
public enum KairoButtonSize: Hashable, Sendable {
    case regular
    case compact

    public var height: CGFloat {
        switch self {
        case .regular: LayoutTokens.Controls.regularHeight
        case .compact: LayoutTokens.Controls.compactHeight
        }
    }

    public var horizontalPadding: CGFloat {
        switch self {
        case .regular: SpacingTokens.Control.horizontalPadding
        case .compact: SpacingTokens.Control.horizontalPaddingCompact
        }
    }

    public var iconSize: CGFloat {
        switch self {
        case .regular: LayoutTokens.Controls.regularIconSize
        case .compact: LayoutTokens.Controls.compactIconSize
        }
    }

    public var font: Font {
        switch self {
        case .regular: TypographyTokens.controlLabel
        case .compact: TypographyTokens.controlLabelCompact
        }
    }
}
