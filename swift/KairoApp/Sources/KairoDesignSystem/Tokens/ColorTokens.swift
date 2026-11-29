import SwiftUI

/// Core semantic color tokens for Kairo's design system.
/// Includes theme border, shadow, and hover roles.
public enum ColorTokens {
    // MARK: - Surfaces

    /// Primary elevated surface (e.g. toolbar shell, active switch fill, primary cards).
    public static let primary = Color.adaptive(light: 0xFFFFFF, dark: 0x121213)

    /// Secondary recessed/control surface (e.g. secondary buttons, segmented track).
    public static let secondary = Color.adaptive(light: 0xEFEFF4, dark: 0x080809)

    // MARK: - Content

    /// High-contrast primary foreground for titles and active controls.
    public static let contentPrimary = Color.adaptive(light: 0x141417, dark: 0xF5F5F7)

    /// Medium-contrast foreground for secondary buttons, inactive tabs, and inactive switches.
    public static let contentSecondary = Color.adaptive(light: 0x575762, dark: 0x949499)

    /// Low-contrast dimmed foreground for muted labels, metadata, and disabled states.
    public static let contentDimmed = Color.adaptive(light: 0x9898A4, dark: 0x555559)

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
        darkOpacity: 0.05
    )

    /// Subtle hover lift for secondary-filled controls.
    public static let secondaryHover = Color.adaptive(light: 0xE5E5EC, dark: 0x1A1A1C)

    /// Default hairline border theme color.
    public static let borderPrimary = Color.adaptive(
        light: 0x000000,
        lightOpacity: 0.10,
        dark: 0xFFFFFF,
        darkOpacity: 0.07
    )

    /// Accent border role for active/differentiated states.
    public static let borderAccent = Color(hex: 0xFB530B, opacity: 0.40)

    /// Shadow color role for elevated solid controls.
    public static let shadowControl = Color.adaptive(
        light: 0x000000,
        lightOpacity: 0.08,
        dark: 0x000000,
        darkOpacity: 0.45
    )

    /// Shadow color role for floating toolbar panels.
    public static let shadowToolbar = Color.adaptive(
        light: 0x000000,
        lightOpacity: 0.16,
        dark: 0x000000,
        darkOpacity: 0.60
    )
}
