import CoreFoundation

/// Stroke width tokens only. Border colors are theme roles in `ColorTokens`.
public enum BorderTokens {
    /// Main application border width used everywhere a border is drawn.
    public static let hairlineBorder: CGFloat = 0.5

    /// Reflection border stroke width in dark mode.
    public static let darkReflectionBorder: CGFloat = 1

    /// Width of each line in `KairoToolbarDivider`.
    public static let dividerLine: CGFloat = 0.5

    /// Accent border width for selected chips.
    public static let selectedBorder: CGFloat = 2
}
