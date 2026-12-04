import SwiftUI
import KairoDesignSystem

/// Non-interactive dashed ghost preview that follows the pointer over empty timeline lanes
/// so the user sees the exact slot where clicking will insert a new Zoom or Mask block.
public struct TimelineGhostBlockView: View {
    private let accentColor: Color
    private let title: String
    private let width: CGFloat
    private let height: CGFloat

    public init(
        accentColor: Color,
        title: String,
        width: CGFloat,
        height: CGFloat
    ) {
        self.accentColor = accentColor
        self.title = title
        self.width = max(LayoutTokens.Editor.timelineBlockMinWidth, width)
        self.height = height
    }

    public var body: some View {
        let cornerRadius = LayoutTokens.Editor.timelineBlockCornerRadius

        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(accentColor.opacity(0.16))

            if width >= 24 {
                HStack(spacing: SpacingTokens.xs) {
                    KairoIconView(
                        .plus,
                        size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs
                    )

                    if width >= 60 {
                        Text(title)
                            .font(TypographyTokens.monoSmall)
                            .lineLimit(1)
                    }
                }
                .foregroundStyle(accentColor)
                .padding(.horizontal, SpacingTokens.sm)
            }
        }
        .frame(width: width, height: height)
        .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    accentColor.opacity(0.75),
                    style: StrokeStyle(
                        lineWidth: LayoutTokens.Editor.timelineGhostBorderWidth,
                        lineCap: .round,
                        dash: [
                            LayoutTokens.Editor.timelineGhostDashLength,
                            LayoutTokens.Editor.timelineGhostDashGap,
                        ]
                    )
                )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
