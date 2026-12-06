import SwiftUI
import KairoDesignSystem

/// Subtle neutral borderless rounded lane showing where blocks can be placed along a timeline row.
public struct TimelineTrackLaneBackgroundView: View {
    private let width: CGFloat
    private let height: CGFloat

    public init(width: CGFloat, height: CGFloat) {
        self.width = width
        self.height = height
    }

    public var body: some View {
        RoundedRectangle(
            cornerRadius: LayoutTokens.Editor.timelineBlockCornerRadius,
            style: .continuous
        )
        .fill(ColorTokens.timelineLaneSurface)
        .frame(width: width, height: height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
