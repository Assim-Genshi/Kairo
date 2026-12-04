import SwiftUI
import KairoDesignSystem

/// Fixed transparent left-column icon indicator matching a scrollable timeline lane's height.
/// Displays track details in a hover tooltip without adding heavy chrome to the timeline canvas.
public struct TimelineTrackHeaderView: View {
    private let style: TimelineTrackStyle
    private let height: CGFloat
    private let count: Int?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    public init(style: TimelineTrackStyle, height: CGFloat? = nil, count: Int? = nil) {
        self.style = style
        self.height = height ?? style.rowHeight
        self.count = count
    }

    private var tooltipText: String {
        guard let count else { return style.title }
        if count == 0 {
            return "\(style.title) · Empty"
        }
        return "\(style.title) · \(count)"
    }

    public var body: some View {
        ZStack {
            KairoIconView(style.icon, size: LayoutTokens.Controls.compactIconSize)
                .foregroundStyle(isHovered ? style.accentColor : ColorTokens.contentSecondary)
        }
        .frame(width: LayoutTokens.Editor.timelineHeaderWidth, height: height)
        .contentShape(.rect)
        .onHover { hovering in
            isHovered = hovering
        }
        .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
        .kairoTooltip(tooltipText, edge: .trailing)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tooltipText)
    }
}
