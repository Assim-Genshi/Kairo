import CoreFoundation

/// Spacing and padding tokens for consistent layout rhythm.
public enum SpacingTokens {
    public static let xxs: CGFloat = 2
    public static let xs: CGFloat = 4
    public static let sm: CGFloat = 6
    public static let md: CGFloat = 10
    public static let lg: CGFloat = 14
    public static let xl: CGFloat = 20

    // MARK: - Semantic Aliases

    public static let iconGap: CGFloat = sm
    public static let controlHorizontal: CGFloat = 12
    public static let controlHorizontalCompact: CGFloat = 10
    public static let segmentInset: CGFloat = 3
    public static let segmentSpacing: CGFloat = 2
}
