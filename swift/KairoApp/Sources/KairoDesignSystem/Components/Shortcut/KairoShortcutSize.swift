import SwiftUI

/// Key cap size system for `KairoShortcutView`.
///
/// Every metric derives proportionally from `keyHeight` via `LayoutTokens.Shortcut`
/// so `.standard` and `.compact` key caps stay visually consistent.
public enum KairoShortcutSize: Sendable, Hashable, CaseIterable {
    /// Standalone shortcut sized for inspector rows, command rows, and lists.
    case standard

    /// Smaller shortcut sized for floating `KairoTooltipView` bubbles.
    case compact

    /// Total cap height, physical depth shell included.
    public var keyHeight: CGFloat {
        switch self {
        case .standard: LayoutTokens.Shortcut.keyHeight
        case .compact: LayoutTokens.Shortcut.compactKeyHeight
        }
    }

    /// Continuous corner radius of the outer shell.
    public var cornerRadius: CGFloat {
        LayoutTokens.Shortcut.keyCornerRadius(forHeight: keyHeight)
    }

    /// Horizontal padding inside a key cap.
    public var horizontalPadding: CGFloat {
        LayoutTokens.Shortcut.keyHorizontalPadding(forHeight: keyHeight)
    }

    /// Gap between adjacent key caps.
    public var spacing: CGFloat {
        LayoutTokens.Shortcut.keySpacing(forHeight: keyHeight)
    }

    /// Key label font derived from cap height.
    public var font: Font {
        TypographyTokens.shortcutKeycap(
            size: LayoutTokens.Shortcut.keyFontSize(forHeight: keyHeight)
        )
    }
}
