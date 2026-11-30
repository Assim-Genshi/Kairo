import CoreFoundation

/// Shadow blur radii and offsets only. Shadow colors are theme roles in `ColorTokens`.
public enum ShadowTokens {
    public static let controlBlur: CGFloat = 2
    public static let controlOffsetY: CGFloat = 1

    /// Blur radius for the soft accent glow at the bottom of the primary button.
    public static let glowBlur: CGFloat = 8

    public static let toolbarBlur: CGFloat = controlBlur
    public static let toolbarOffsetY: CGFloat = controlOffsetY
}
