import SwiftUI

/// Typography tokens (font sizes and weights).
public enum TypographyTokens {
    public static let controlLabelSize: CGFloat = 14
    public static let controlLabelCompactSize: CGFloat = 12.5
    public static let segmentLabelSize: CGFloat = 14
    public static let verticalSegmentLabelSize: CGFloat = 11.5
    public static let timerSize: CGFloat = 15
    public static let captionSize: CGFloat = 11.5
    public static let sectionTitleSize: CGFloat = 13
    public static let inspectorSectionTitleSize: CGFloat = 15
    public static let inspectorLabelSize: CGFloat = 12
    public static let monoSmallSize: CGFloat = 11
    public static let windowTitleSize: CGFloat = 16
    public static let settingsPageTitleSize: CGFloat = 22
    public static let tooltipLabelSize: CGFloat = sectionTitleSize

    public static let controlLabel: Font = .system(size: controlLabelSize, weight: .medium)
    public static let controlLabelCompact: Font = .system(size: controlLabelCompactSize, weight: .medium)
    public static let segmentLabel: Font = .system(size: segmentLabelSize, weight: .medium)
    public static let verticalSegmentLabel: Font = .system(size: verticalSegmentLabelSize, weight: .medium)
    public static let timer: Font = .system(size: timerSize, weight: .semibold).monospacedDigit()
    public static let caption: Font = .system(size: captionSize, weight: .regular)
    public static let sectionTitle: Font = .system(size: sectionTitleSize, weight: .semibold)
    public static let inspectorSectionTitle: Font = .system(size: inspectorSectionTitleSize, weight: .semibold)
    public static let inspectorLabel: Font = .system(size: inspectorLabelSize, weight: .medium)
    public static let monoSmall: Font = .system(size: monoSmallSize, weight: .medium).monospacedDigit()
    public static let windowTitle: Font = .system(size: windowTitleSize, weight: .semibold)
    public static let settingsPageTitle: Font = .system(size: settingsPageTitleSize, weight: .bold)
    public static let tooltipLabel: Font = .system(size: tooltipLabelSize, weight: .medium)

    public static func shortcutKeycap(size: CGFloat) -> Font {
        .system(size: size, weight: .semibold)
    }
}
