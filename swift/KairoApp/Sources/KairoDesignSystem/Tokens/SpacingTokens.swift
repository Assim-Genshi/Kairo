import CoreFoundation

/// Single padding, gap, and margin scale (`xxs`...`huge`) plus semantic aliases.
public enum SpacingTokens {
    public static let xxs: CGFloat = 2
    public static let xs: CGFloat = 4
    public static let sm: CGFloat = 8
    public static let md: CGFloat = 12
    public static let lg: CGFloat = 16
    public static let xl: CGFloat = 24
    public static let xxl: CGFloat = 34
    public static let huge: CGFloat = 44

    public enum Screen {
        public static let toolbarBottomOffset: CGFloat = xxl
        public static let windowMargin: CGFloat = xl
        public static let shadowCanvasPadding: CGFloat = xxl
    }

    public enum Control {
        public static let horizontalPadding: CGFloat = sm
        public static let horizontalPaddingCompact: CGFloat = md
        public static let iconGap: CGFloat = sm
        public static let containerInset: CGFloat = xxs
        public static let containerItemGap: CGFloat = xxs
        public static let toolbarPadding: CGFloat = sm - 2
    }

    public enum Stack {
        public static let tight: CGFloat = sm
        public static let regular: CGFloat = md
        public static let relaxed: CGFloat = lg
    }
}
