import SwiftUI
import KairoDesignSystem

/// Subtle rounded lane backdrop showing where blocks belong along a timeline track row.
public struct TimelineTrackLaneBackgroundView: View {
    private let fillColor: Color
    private let borderColor: Color
    private let width: CGFloat
    private let height: CGFloat

    public init(
        trackAccent: Color,
        width: CGFloat,
        height: CGFloat
    ) {
        self.fillColor = ColorTokens.timelineLaneFill(for: trackAccent)
        self.borderColor = ColorTokens.timelineLaneBorder(for: trackAccent)
        self.width = width
        self.height = height
    }

    public init(
        neutralWidth width: CGFloat,
        height: CGFloat
    ) {
        self.fillColor = ColorTokens.timelineLaneNeutralFill
        self.borderColor = ColorTokens.borderPrimary
        self.width = width
        self.height = height
    }

    public var body: some View {
        let cornerRadius = LayoutTokens.Editor.timelineBlockCornerRadius

        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(fillColor)
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: BorderTokens.hairlineBorder)
            }
            .frame(width: width, height: height)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
