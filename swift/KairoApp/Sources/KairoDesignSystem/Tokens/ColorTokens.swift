import SwiftUI

/// Core color tokens for Kairo's design system.
/// Update values here to re-theme the entire app consistently.
public enum ColorTokens {
    // MARK: - Surfaces

    /// Primary elevated surface (e.g. toolbar shell, active switch fill, primary cards).
    public static let primary = Color.adaptive(light: 0xFFFFFF, dark: 0x161619)

    /// Secondary recessed/control surface (e.g. secondary buttons, segmented track).
    public static let secondary = Color.adaptive(light: 0xEFEFF4, dark: 0x242429)

    // MARK: - Content

    /// High-contrast primary foreground for titles and active controls.
    public static let contentPrimary = Color.adaptive(light: 0x141417, dark: 0xF5F5F7)

    /// Medium-contrast foreground for secondary buttons, inactive tabs, and inactive switches.
    public static let contentSecondary = Color.adaptive(light: 0x575762, dark: 0xA1A1AA)

    /// Low-contrast dimmed foreground for muted labels, metadata, and disabled states.
    public static let contentDimmed = Color.adaptive(light: 0x9898A4, dark: 0x63636E)

    // MARK: - Accent

    /// Primary brand accent (`#fb530b`).
    public static let accentPrimary = Color(hex: 0xFB530B)

    /// Secondary brand accent (`#fe8547`) used for hover emphasis and highlights.
    public static let accentSecondary = Color(hex: 0xFE8547)

    // MARK: - Interactive States & Borders

    /// Subtle pointer-hover wash for borderless controls (e.g. off-state switches, inactive tabs).
    public static let hoverWash = Color.adaptive(
        light: 0x000000,
        lightOpacity: 0.05,
        dark: 0xFFFFFF,
        darkOpacity: 0.06
    )

    /// Subtle hover lift for secondary-filled controls.
    public static let secondaryHover = Color.adaptive(light: 0xE5E5EC, dark: 0x2E2E35)

    /// Hairline border for elevated surfaces and active pills.
    public static let borderSubtle = Color.adaptive(
        light: 0x000000,
        lightOpacity: 0.08,
        dark: 0xFFFFFF,
        darkOpacity: 0.10
    )

    /// Soft accent ring used for focus / active differentiation.
    public static let accentBorder = Color(hex: 0xFB530B, opacity: 0.35)
}
