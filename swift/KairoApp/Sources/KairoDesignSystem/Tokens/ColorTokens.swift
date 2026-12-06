import SwiftUI

/// Core semantic color tokens for Kairo's design system.
/// Includes theme border, shadow, and hover roles.
public enum ColorTokens {
    // MARK: - Surfaces

    /// Primary elevated surface (e.g. toolbar shell, active switch fill, primary cards).
    public static let primary = Color.adaptive(light: 0xFFFFFF, dark: 0x1B1B1D)

    /// Secondary recessed/control surface (e.g. secondary buttons, segmented track).
    public static let secondary = Color.adaptive(light: 0xEFEFF4, dark: 0x070708)

    // MARK: - Content

    /// High-contrast primary foreground for titles and active controls.
    public static let contentPrimary = Color.adaptive(light: 0x141417, dark: 0xFFFFFF)

    /// Medium-contrast foreground for secondary buttons, inactive tabs, and inactive switches.
    public static let contentSecondary = Color.adaptive(light: 0x575762, dark: 0xB2B2B8)

    /// Low-contrast dimmed foreground for muted labels, metadata, and disabled states.
    public static let contentDimmed = Color.adaptive(light: 0x9898A4, dark: 0x6E6E75)

    // MARK: - Accent

    /// Primary brand accent (`#fb530b`).
    public static let accentPrimary = Color(hex: 0xFB530B)

    /// Secondary brand accent (`#fe8547`) used for hover emphasis and highlights.
    public static let accentSecondary = Color(hex: 0xFE8547)

    // MARK: - Theme Interaction, Border & Shadow Roles

    /// Subtle pointer-hover wash for transparent controls (off-state switches, inactive tabs).
    public static let hoverWash = Color.adaptive(
        light: 0x000000,
        lightOpacity: 0.05,
        dark: 0xFFFFFF,
        darkOpacity: 0.08
    )

    /// Subtle hover lift for secondary-filled controls.
    public static let secondaryHover = Color.adaptive(light: 0xE5E5EC, dark: 0x262629)

    /// Default hairline border theme color.
    public static let borderPrimary = Color.adaptive(
        light: 0x000000,
        lightOpacity: 0.10,
        dark: 0xFFFFFF,
        darkOpacity: 0.14
    )

    /// Lighter secondary divider line used alongside `borderPrimary` on opaque light/dark surfaces.
    public static let borderHighlight = Color.adaptive(
        light: 0x000000,
        lightOpacity: 0.045,
        dark: 0xFFFFFF,
        darkOpacity: 0.36
    )

    /// Lighter secondary divider line used alongside `borderPrimary` on translucent glass surfaces.
    public static let borderHighlightTranslucent = Color.adaptive(
        light: 0xFFFFFF,
        lightOpacity: 0.80,
        dark: 0xFFFFFF,
        darkOpacity: 0.36
    )

    /// Accent border role for active/differentiated states.
    public static let borderAccent = Color(hex: 0xFB530B, opacity: 0.40)

    /// Shadow color role for elevated solid controls.
    public static let shadowControl = Color.adaptive(
        light: 0x000000,
        lightOpacity: 0.08,
        dark: 0x000000,
        darkOpacity: 0.55
    )

    /// Shadow color role for floating toolbar panels (matches control/tab shadow).
    public static let shadowToolbar = shadowControl

    /// Shadow color role for floating workspace island panels (matches toolbar shadow).
    public static let shadowFloatingPanel = shadowToolbar

    // MARK: - Capture Picker Overlay Roles

    /// Dimmed backdrop rendered outside the active capture selection.
    public static let pickerDim = Color(hex: 0x000000, opacity: 0.46)

    /// Subtle outline drawn around inactive candidate windows during picking.
    public static let pickerOutline = Color(hex: 0xFFFFFF, opacity: 0.24)

    /// Accent wash drawn over the currently hovered candidate window.
    public static let pickerHighlightFill = Color(hex: 0xFB530B, opacity: 0.14)

    /// Crisp framing stroke for the active area selection rectangle.
    public static let pickerSelectionBorder = Color.white

    // MARK: - Editor & Timeline Roles

    /// Neutral stage behind the video preview canvas and floating editor panels.
    public static let editorStageBackground = primary

    /// Subtle dot color for the canvas grid background behind the editor and library.
    public static let canvasDot = Color.adaptive(
        light: 0x000000,
        lightOpacity: 0.14,
        dark: 0xFFFFFF,
        darkOpacity: 0.14
    )

    /// Subtle elevated card fill used for library cards and timeline headers.
    public static let editorCardSurface = Color.adaptive(light: 0xF7F7FA, dark: 0x161618)

    /// Background surface for the editor sidebar (rail + inspector pane).
    public static let sidebarColor = secondary

    /// Main video clip track accent.
    public static let trackClip = accentPrimary

    /// Zoom keyframe track accent.
    public static let trackZoom = Color(hex: 0x8B5CF6)

    /// Deeper shade of `trackZoom` for selected zoom block borders.
    public static let trackZoomBorder = Color(hex: 0x5B21B6)

    /// Privacy mask / highlight track accent.
    public static let trackMask = Color(hex: 0xF59E0B)

    /// Deeper shade of `trackMask` for selected mask block borders.
    public static let trackMaskBorder = Color(hex: 0xB45309)

    /// Voice-over narration track accent.
    public static let trackVoiceOver = Color(hex: 0x10B981)

    /// Deeper shade of `trackVoiceOver` for selected voice-over block borders.
    public static let trackVoiceOverBorder = Color(hex: 0x047857)

    /// Camera layout override track accent.
    public static let trackLayout = Color(hex: 0x06B6D4)

    /// Deeper shade of `trackLayout` for selected camera layout block borders.
    public static let trackLayoutBorder = Color(hex: 0x0E7490)

    /// Mask exposure warning strip accent.
    public static let trackWarning = Color(hex: 0xEF4444)

    /// Cut-seam cursor transition badge accent.
    public static let trackSeam = accentPrimary

    /// Subtle neutral recessed lane fill used behind the video clip track.
    public static let timelineLaneNeutralFill = hoverWash

    /// Soft tinted lane fill communicating which track type belongs in an empty timeline row.
    public static func timelineLaneFill(for trackColor: Color) -> Color {
        trackColor.opacity(0.08)
    }

    /// Subtle tinted hairline border framing a timeline track lane.
    public static func timelineLaneBorder(for trackColor: Color) -> Color {
        trackColor.opacity(0.22)
    }
}
