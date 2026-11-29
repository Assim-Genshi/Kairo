import SwiftUI

/// Typography tokens (font sizes and weights).
public enum TypographyTokens {
    public static let controlLabelSize: CGFloat = 14
    public static let controlLabelCompactSize: CGFloat = 12.5
    public static let segmentLabelSize: CGFloat = 14
    public static let captionSize: CGFloat = 11.5

    public static let controlLabel: Font = .system(size: controlLabelSize, weight: .medium)
    public static let controlLabelCompact: Font = .system(size: controlLabelCompactSize, weight: .medium)
    public static let segmentLabel: Font = .system(size: segmentLabelSize, weight: .medium)
    public static let caption: Font = .system(size: captionSize, weight: .regular)
}
