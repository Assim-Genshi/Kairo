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
        public static let compactDotSize: CGFloat = 2.5
        public static let compactDotSpacing: CGFloat = 2.5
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
        public static let ghostBorderWidth: CGFloat = 1
        public static let ghostDashLength: CGFloat = 4
        public static let ghostDashGap: CGFloat = 3
        public static let ghostIconSize: CGFloat = Controls.compactIconSize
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

        /// Inner horizontal padding of the bubble.
        public static let paddingHorizontal: CGFloat = SpacingTokens.sm

        /// Inner vertical padding of the bubble.
        public static let paddingVertical: CGFloat = SpacingTokens.xs

        /// Gap between the info label and the shortcut key caps.
        public static let contentSpacing: CGFloat = SpacingTokens.sm

        /// Gap between the anchor view and the bubble.
        public static let offset: CGFloat = SpacingTokens.xs

        /// Minimum clearance kept between the bubble and the window edges.
        public static let windowMargin: CGFloat = SpacingTokens.sm

        /// Corner radius of the pill: half the bubble height, capped by `RadiusTokens.pill`.
        public static func cornerRadius(forHeight height: CGFloat) -> CGFloat {
            min(height / 2, RadiusTokens.pill)
        }
    }

    public enum Shortcut {
        /// Height of the standard key cap, depth shell included.
        public static let keyHeight: CGFloat = 22

        /// Height of the compact cap, used inside `KairoTooltipView`. Derived from `keyHeight`.
        public static let compactKeyHeight: CGFloat = keyHeight - SpacingTokens.xs

        /// Corner radius of the cap's outer shell, as a fraction of its height.
        public static func keyCornerRadius(forHeight height: CGFloat) -> CGFloat {
            height * 0.28
        }

        /// Horizontal padding inside a cap, as a fraction of its height.
        public static func keyHorizontalPadding(forHeight height: CGFloat) -> CGFloat {
            height * 0.32
        }

        /// Label font size inside a cap, as a fraction of its height.
        public static func keyFontSize(forHeight height: CGFloat) -> CGFloat {
            height * 0.52
        }

        /// Gap between key caps, as a fraction of the cap height.
        public static func keySpacing(forHeight height: CGFloat) -> CGFloat {
            height * 0.18
        }
    }

    public enum MenuBar {
        public static let iconSize: CGFloat = 18
    }

    public enum SettingsPanel {
        public static let sidebarWidth: CGFloat = 92
        public static let sidebarTopInset: CGFloat = SpacingTokens.huge
        public static let contentWidth: CGFloat = 480
        public static let windowHeight: CGFloat = 520
        public static let aboutLogoSize: CGFloat = 40
    }

    public enum Tour {
        public static let windowWidth: CGFloat = 600
        public static let windowHeight: CGFloat = 460
        public static let artworkHeight: CGFloat = 224
        public static let appIconSize: CGFloat = 148
        public static let placeholderIconSize: CGFloat = 48
        public static let descriptionMaxWidth: CGFloat = 460
        public static let indicatorHeight: CGFloat = 6
        public static let indicatorActiveWidth: CGFloat = 20
        public static let indicatorInactiveWidth: CGFloat = 6
        public static let backButtonMinWidth: CGFloat = 108
        public static let primaryButtonMinWidth: CGFloat = 180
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
        public static let areaSelectionCornerRadius: CGFloat = RadiusTokens.sm
        public static let cornerHandleSize: CGFloat = 22
        public static let cornerHitRadius: CGFloat = 18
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

    public enum CanvasBackground {
        /// Distance between adjacent dot centers in the dotted canvas grid.
        public static let dotSpacing: CGFloat = SpacingTokens.lg + SpacingTokens.xs
        /// Diameter of each dot in the dotted canvas grid.
        public static let dotSize: CGFloat = SpacingTokens.xxs
    }

    public enum TrafficLights {
        /// Base horizontal clearance reserved for macOS window traffic lights.
        public static let clearance: CGFloat = 70

        /// X-coordinate of the close button center from the window's leading edge.
        public static let centerX: CGFloat = 24

        /// Y-coordinate of the traffic lights center from the window's top edge.
        public static let centerY: CGFloat = 26

        /// Distance between adjacent traffic light button centers.
        public static let spacing: CGFloat = 20

        /// Height of the title bar container accommodating the repositioned traffic lights.
        public static let bandHeight: CGFloat = 52

        /// Top offset for traffic lights when vertically stacked.
        public static let stackTop: CGFloat = 22

        /// Band height for traffic lights when vertically stacked.
        public static let verticalBandHeight: CGFloat = 80

        /// Dynamic width clearance for the traffic lights (0 in full screen mode).
        public static func clearance(isFullScreen: Bool) -> CGFloat {
            isFullScreen ? 0 : clearance
        }
    }

    public enum Editor {
        public static let windowMinWidth: CGFloat = 1120
        public static let windowMinHeight: CGFloat = 720
        public static let windowDefaultWidth: CGFloat = 1360
        public static let windowDefaultHeight: CGFloat = 860

        public static let titleBarHeight: CGFloat = TrafficLights.bandHeight
        public static let recentProjectsMenuLimit: Int = 6

        public static let libraryMinWidth: CGFloat = 680
        public static let libraryMinHeight: CGFloat = 460
        public static let libraryDefaultWidth: CGFloat = 900
        public static let libraryDefaultHeight: CGFloat = 620
        public static let libraryCardMinWidth: CGFloat = 240
        public static let libraryCardThumbnailAspectRatio: CGFloat = 16.0 / 10.0
        public static let librarySearchMaxWidth: CGFloat = 260

        public static let sidebarRailWidth: CGFloat = 72
        public static let sidebarContentWidth: CGFloat = 296
        public static let sidebarTotalWidth: CGFloat =
            sidebarRailWidth
            + BorderTokens.hairlineBorder
            + sidebarContentWidth
            + (FloatingPanel.outerPadding * 2)
        public static let railButtonSize: CGFloat = 40

        public static let toolbarHeight: CGFloat = 54
        public static let playButtonWidth: CGFloat = 56
        public static let toolbarZoomSliderWidth: CGFloat = 136
        public static let timelineToolsPadding: CGFloat = SpacingTokens.xs
        public static let timelineToolsSpacing: CGFloat = SpacingTokens.xs
        public static let timelineToolsWidth: CGFloat = Controls.compactHeight + (timelineToolsPadding * 2)
        public static let timelineToolsCornerRadius: CGFloat = RadiusTokens.concentricOuter(
            inner: RadiusTokens.control,
            padding: timelineToolsPadding
        )
        public static let timelineRulerHeight: CGFloat = 30
        public static let timelineRulerDotSize: CGFloat = 3
        public static let timelineRulerLabelInset: CGFloat = 24
        public static let timelineRulerBottomGap: CGFloat = SpacingTokens.xs
        public static let timelineIslandPadding: CGFloat = SpacingTokens.sm
        public static let timelineEdgeFadeWidth: CGFloat = SpacingTokens.xl
        public static let timelineTrailingHeadroomRatio: Double = 0.20
        public static let timelineMinDurationMs: Double = 10_000.0
        public static let timelineTrackHeight: CGFloat = 56
        public static let timelineCompactTrackHeight: CGFloat = timelineTrackHeight - 10
        /// Fits the floating island with its transparent ruler plus the 3 default tracks (Video, Zoom, Masks).
        public static let timelineDefaultHeight: CGFloat =
            timelineRulerHeight
            + timelineRulerBottomGap
            + timelineTrackHeight
            + (timelineCompactTrackHeight * 3)
            + (SpacingTokens.xs * 2)
            + FloatingPanel.outerPadding
        public static let timelineMinHeight: CGFloat = timelineDefaultHeight
        public static let timelineExposureStripHeight: CGFloat = 24
        public static let timelineWarningBarHeight: CGFloat = 3
        public static let timelineClipCornerRadius: CGFloat = RadiusTokens.sm
        public static let timelineBlockCornerRadius: CGFloat = RadiusTokens.sm
        public static let timelineClipSeamGap: CGFloat = 24
        public static let timelineGhostBorderWidth: CGFloat = 1.25
        public static let timelineGhostDashLength: CGFloat = 5
        public static let timelineGhostDashGap: CGFloat = 4
        public static let timelineClipThumbnailInset: CGFloat = SpacingTokens.xs
        public static let timelineClipThumbnailCornerRadius: CGFloat = RadiusTokens.concentricInner(
            outer: timelineClipCornerRadius,
            padding: timelineClipThumbnailInset
        )
        public static let timelineClipThumbnailMaxDimension: CGFloat = 160
        public static let timelineHandleWidth: CGFloat = 8
        public static let timelineMinHandleWidth: CGFloat = 5
        public static let timelineBlockMinWidth: CGFloat = 14
        public static let timelineSeamPillSize: CGFloat = 20
        public static let timelineSnapThresholdPx: CGFloat = 6
        public static let timelineMinClipLengthMs: Double = 250.0
        public static let timelineMinLayoutLengthMs: Double = 400.0
        public static let playheadWidth: CGFloat = 2
        public static let playheadKnobSize: CGFloat = timelineRulerHeight - (SpacingTokens.xs * 2)
        public static let playheadKnobCornerRadius: CGFloat = RadiusTokens.xs

        public static let sliderTrackHeight: CGFloat = 4
        public static let sliderThumbSize: CGFloat = 14
        public static let toggleTrackWidth: CGFloat = 34
        public static let toggleTrackHeight: CGFloat = 20
        public static let toggleThumbSize: CGFloat = 16
        public static let colorSwatchSize: CGFloat = 22
        public static let springCurveHeight: CGFloat = 58
        public static let anchorGridButtonSize: CGFloat = 26
        public static let exportSheetWidth: CGFloat = 490
        public static let cropSheetWidth: CGFloat = 760
        public static let cropCanvasHeight: CGFloat = 440
        public static let cropPreviewFrameMaxDimension: CGFloat = 1440
        public static let cropMinNormalizedExtent: Double = 0.08
        public static let maskMinNormalizedExtent: Double = 0.04
        public static let cropHandleSize: CGFloat = Picker.cornerHandleSize
    }
}
