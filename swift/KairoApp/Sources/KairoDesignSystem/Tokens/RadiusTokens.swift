import CoreFoundation

/// Corner radius tokens across all Kairo controls and containers.
public enum RadiusTokens {
    public static let xs: CGFloat = 6
    public static let sm: CGFloat = 8
    public static let md: CGFloat = 10
    public static let lg: CGFloat = 14
    public static let xl: CGFloat = 18
    public static let pill: CGFloat = 999

    // MARK: - Semantic Aliases

    public static let control: CGFloat = md
    public static let segmentContainer: CGFloat = lg
    public static let segmentItem: CGFloat = md
    public static let toolbar: CGFloat = xl
}
