import CoreFoundation

/// Shared control, tooltip, shortcut, and segmented-tab geometry tokens.
public enum LayoutTokens {
    /// Shared size system for every control (buttons, sliders, tabs, switches, fields)
    /// so sibling controls always share the exact same outer height.
    public enum Controls {
        public static let regularHeight: CGFloat = 44
        public static let compactHeight: CGFloat = 34

        public static let regularIconSize: CGFloat = 24
        public static let compactIconSize: CGFloat = 18

        public static let dividerHeight: CGFloat = regularHeight - (SpacingTokens.sm * 2)

        /// Inner height (and 1:1 icon-only width) for items embedded inside a padded control container.
        public static func embeddedItemHeight(for outerHeight: CGFloat) -> CGFloat {
            max(0, outerHeight - (SpacingTokens.Control.containerInset * 2))
        }
    }

    public enum Handle {
        public static let columns: Int = 2
        public static let rows: Int = 3
        public static let dotSize: CGFloat = 3
        public static let dotSpacing: CGFloat = 3
        public static let horizontalPadding: CGFloat = SpacingTokens.xs
    }

    public enum SegmentedTabs {
        public static let containerInset: CGFloat = SpacingTokens.Control.containerInset
        public static let itemSpacing: CGFloat = SpacingTokens.Control.containerItemGap
        public static let containerRadius: CGFloat = RadiusTokens.controlContainer
        public static let itemRadius: CGFloat = RadiusTokens.concentricInner(
            outer: containerRadius,
            padding: containerInset
        )
    }

    public enum Tooltip {
        public static let maxWidth: CGFloat = 260
        public static let paddingHorizontal: CGFloat = SpacingTokens.xs
        public static let paddingVertical: CGFloat = SpacingTokens.xs
    }

    public enum Shortcut {
        public static let keyCapMinWidth: CGFloat = 24
        public static let keyCapHeight: CGFloat = 24
        public static let keyCapRadius: CGFloat = RadiusTokens.xs
    }

    public enum MenuBar {
        public static let iconSize: CGFloat = 18
    }

    public enum SettingsPanel {
        public static let contentWidth: CGFloat = 340
    }

    public enum HintPill {
        public static let horizontalPadding: CGFloat = SpacingTokens.md
        public static let verticalPadding: CGFloat = SpacingTokens.sm
        public static let cornerRadius: CGFloat = RadiusTokens.control
        public static let iconSize: CGFloat = Controls.compactIconSize
        public static let chevronSize: CGFloat = Controls.compactIconSize - SpacingTokens.xs
        public static let toolbarGap: CGFloat = SpacingTokens.sm
        public static let maxWidth: CGFloat = 460
        public static let slotHeight: CGFloat = Controls.compactHeight + (verticalPadding * 2)
    }

    public enum Picker {
        public static let hintTopOffset: CGFloat = 56
        public static let highlightStrokeWidth: CGFloat = 2.5
        public static let selectionStrokeWidth: CGFloat = 1.5
        public static let windowOutlineRadius: CGFloat = RadiusTokens.md
        public static let cornerHandleSize: CGFloat = 10
        public static let cornerHitRadius: CGFloat = 14
        public static let minAreaExtent: CGFloat = 16
        public static let actionBarOffset: CGFloat = SpacingTokens.md
        public static let labelBadgeOffset: CGFloat = SpacingTokens.sm
        public static let badgeHorizontalMargin: CGFloat = 80
        public static let badgeVerticalMargin: CGFloat = 24
        public static let actionBarHorizontalMargin: CGFloat = 110
    }

    public enum Cursor {
        public static let diagonalResizeSize: CGFloat = 18
        public static let diagonalResizeInset: CGFloat = 3
        public static let diagonalResizeBarbLength: CGFloat = 5
        public static let diagonalResizeOutlineWidth: CGFloat = 4.5
        public static let diagonalResizeFillWidth: CGFloat = 2
    }
}
