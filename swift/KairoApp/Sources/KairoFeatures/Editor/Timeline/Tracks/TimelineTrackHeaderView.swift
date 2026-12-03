import SwiftUI
import KairoDesignSystem

/// Fixed left-column track label matching a scrollable timeline lane's height and accent color.
public struct TimelineTrackHeaderView: View {
    private let style: TimelineTrackStyle
    private let height: CGFloat
    private let count: Int?

    public init(style: TimelineTrackStyle, height: CGFloat? = nil, count: Int? = nil) {
        self.style = style
        self.height = height ?? style.rowHeight
        self.count = count
    }

    public var body: some View {
        HStack(spacing: SpacingTokens.xs) {
            RoundedRectangle(cornerRadius: RadiusTokens.pill, style: .continuous)
                .fill(style.accentColor)
                .frame(width: 3, height: 14)

            KairoIconView(style.icon, size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs)
                .foregroundStyle(ColorTokens.contentSecondary)

            Text(style.title)
                .font(TypographyTokens.inspectorLabel)
                .foregroundStyle(ColorTokens.contentPrimary)
                .lineLimit(1)

            Spacer(minLength: SpacingTokens.xxs)

            if let count, count > 0 {
                Text("\(count)")
                    .font(TypographyTokens.monoSmall)
                    .foregroundStyle(ColorTokens.contentDimmed)
            }
        }
        .padding(.horizontal, SpacingTokens.sm)
        .frame(width: LayoutTokens.Editor.timelineHeaderWidth, height: height)
        .background(ColorTokens.editorCardSurface)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ColorTokens.borderPrimary)
                .frame(height: BorderTokens.hairlineBorder)
        }
    }
}
