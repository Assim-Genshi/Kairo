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
        public static let verticalItemSpacing: CGFloat = SpacingTokens.xs
        public static let verticalItemPaddingHorizontal: CGFloat = SpacingTokens.xs
        public static let verticalItemPaddingVertical: CGFloat = SpacingTokens.sm
        public static let verticalLabelSpacing: CGFloat = SpacingTokens.xs
        public static let verticalIconSize: CGFloat = Controls.regularIconSize
    }

    public enum HandlePill {
        public static let width: CGFloat = SpacingTokens.xs
        public static let verticalInset: CGFloat = SpacingTokens.xs + SpacingTokens.xxs
    }

    public enum Slider {
        public static let containerInset: CGFloat = SpacingTokens.Control.containerInset
        public static let containerRadius: CGFloat = RadiusTokens.controlContainer
        public static let barRadius: CGFloat = RadiusTokens.concentricInner(
            outer: containerRadius,
            padding: containerInset
        )
        public static let handleWidth: CGFloat = HandlePill.width
        public static let handleVerticalInset: CGFloat = HandlePill.verticalInset
        public static let handleTrailingInset: CGFloat = SpacingTokens.sm
    }

    public enum Toggle {
        public static let containerInset: CGFloat = SpacingTokens.Control.containerInset
        public static let containerRadius: CGFloat = RadiusTokens.controlContainer
        public static let handleRadius: CGFloat = RadiusTokens.concentricInner(
            outer: containerRadius,
            padding: containerInset
        )

        public static func trackWidth(for outerHeight: CGFloat) -> CGFloat {
            (Controls.embeddedItemHeight(for: outerHeight) * 2) + (containerInset * 2)
        }
    }

    public enum Chip {
        public static let cornerRadius: CGFloat = RadiusTokens.sm
        public static let selectedBorderWidth: CGFloat = BorderTokens.selectedBorder
        public static let iconSize: CGFloat = Controls.regularIconSize
        public static let imageInset: CGFloat = SpacingTokens.sm
        public static let curveInset: CGFloat = SpacingTokens.sm
        public static let curveLineWidth: CGFloat = 2
        public static let aspectBoxInset: CGFloat = SpacingTokens.sm
        public static let aspectBoxCornerRadius: CGFloat = SpacingTokens.xxs + 1
        public static let titleSpacing: CGFloat = SpacingTokens.xs
    }

    public enum RecordingTimer {
        public static let dotSize: CGFloat = SpacingTokens.sm
        public static let dotGap: CGFloat = SpacingTokens.sm
        public static let pauseBarWidth: CGFloat = SpacingTokens.xxs
        public static let pauseBarGap: CGFloat = SpacingTokens.xxs
        public static let horizontalPadding: CGFloat = SpacingTokens.md
        public static let containerRadius: CGFloat = RadiusTokens.controlContainer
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

    public enum FloatingPanel {
        public static let outerPadding: CGFloat = SpacingTokens.sm
        public static let panelGap: CGFloat = SpacingTokens.sm
        public static let contentPadding: CGFloat = SpacingTokens.md
        public static let railPadding: CGFloat = SpacingTokens.xs
        public static let cornerRadius: CGFloat = RadiusTokens.floatingPanel
    }

    public enum Editor {
        public static let windowMinWidth: CGFloat = 1120
        public static let windowMinHeight: CGFloat = 720
        public static let windowDefaultWidth: CGFloat = 1360
        public static let windowDefaultHeight: CGFloat = 860

        public static let libraryMinWidth: CGFloat = 680
        public static let libraryMinHeight: CGFloat = 460
        public static let libraryDefaultWidth: CGFloat = 900
        public static let libraryDefaultHeight: CGFloat = 620
        public static let libraryCardMinWidth: CGFloat = 240

        public static let sidebarRailWidth: CGFloat = 72
        public static let sidebarContentWidth: CGFloat = 296
        public static let sidebarTotalWidth: CGFloat =
            sidebarRailWidth
            + sidebarContentWidth
            + FloatingPanel.panelGap
            + (FloatingPanel.outerPadding * 2)
        public static let railButtonSize: CGFloat = 40

        public static let toolbarHeight: CGFloat = 54
        public static let timelineMinHeight: CGFloat = 216
        public static let timelineDefaultHeight: CGFloat = 244
        public static let timelineHeaderWidth: CGFloat = 112
        public static let timelineRulerHeight: CGFloat = 26
        public static let timelineTrackHeight: CGFloat = 38
        public static let timelineCompactTrackHeight: CGFloat = 30
        public static let timelineHandleWidth: CGFloat = 8
        public static let timelineBlockMinWidth: CGFloat = 14
        public static let timelineSeamPillSize: CGFloat = 22
        public static let playheadWidth: CGFloat = 2
        public static let playheadKnobSize: CGFloat = 12

        public static let sliderTrackHeight: CGFloat = 4
        public static let sliderThumbSize: CGFloat = 14
        public static let toggleTrackWidth: CGFloat = 34
        public static let toggleTrackHeight: CGFloat = 20
        public static let toggleThumbSize: CGFloat = 16
        public static let colorSwatchSize: CGFloat = 22
        public static let springCurveHeight: CGFloat = 58
        public static let anchorGridButtonSize: CGFloat = 26
        public static let exportSheetWidth: CGFloat = 490
        public static let cropHandleSize: CGFloat = 10
    }
}
