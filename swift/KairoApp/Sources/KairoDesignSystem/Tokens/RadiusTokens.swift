import CoreFoundation

/// Centralized corner-radius scale with mathematically derived concentric radii.
/// Always pair these tokens with `style: .continuous`.
public enum RadiusTokens {
    public static let xs: CGFloat = 6
    public static let sm: CGFloat = 12
    public static let md: CGFloat = 14
    public static let lg: CGFloat = 16

    public static let control: CGFloat = lg
    public static let card: CGFloat = control + SpacingTokens.sm
    public static let window: CGFloat = control + SpacingTokens.md
    public static let pill: CGFloat = 999

    // MARK: - Concentric Math

    /// Computes a mathematically concentric inner radius inside a padded container.
    public static func concentricInner(outer: CGFloat, padding: CGFloat) -> CGFloat {
        max(0, outer - padding)
    }

    /// Computes a mathematically concentric outer shell radius around padded child controls.
    public static func concentricOuter(inner: CGFloat, padding: CGFloat) -> CGFloat {
        inner + padding
    }

    /// Outer radius for segmented-tab and switch-group control containers.
    public static let controlContainer: CGFloat = control

    /// Inner radius for items inside a padded control container (`control - containerInset`).
    public static let controlContainerItem: CGFloat = concentricInner(
        outer: controlContainer,
        padding: SpacingTokens.Control.containerInset
    )

    /// Outer radius for the floating toolbar shell (`control + toolbarPadding`).
    public static let toolbar: CGFloat = concentricOuter(
        inner: control,
        padding: SpacingTokens.Control.toolbarPadding
    )

    /// Outer radius for floating workspace island panels (`control + xs`).
    public static let floatingPanel: CGFloat = concentricOuter(
        inner: control,
        padding: SpacingTokens.xs
    )
}
