import CoreFoundation

/// Shadow blur radii and offsets only. Shadow colors are theme roles in `ColorTokens`.
public enum ShadowTokens {
    public static let controlBlur: CGFloat = 2
    public static let controlOffsetY: CGFloat = 1

    /// Blur radius for the soft accent glow at the bottom of the primary button.
    public static let glowBlur: CGFloat = 8

    public static let toolbarBlur: CGFloat = controlBlur
    public static let toolbarOffsetY: CGFloat = controlOffsetY

    /// Shadow geometry for floating workspace island panels (matches toolbar shadow).
    public static let floatingPanelBlur: CGFloat = toolbarBlur
    public static let floatingPanelOffsetY: CGFloat = toolbarOffsetY

    /// Tight elevation for hover tooltips so small bubbles read crisply without a wide halo.
    public static let tooltipBlur: CGFloat = 4
    public static let tooltipOffsetY: CGFloat = 2
}
