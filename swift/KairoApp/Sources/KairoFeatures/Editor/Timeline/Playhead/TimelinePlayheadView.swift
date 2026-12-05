import SwiftUI
import KairoDesignSystem

/// Draggable vertical playhead indicator spanning the fixed timeline ruler and visible tracks.
/// Positions itself in viewport coordinates using `scrollOffsetX` so it stays locked to both
/// the pinned ruler and horizontally scrolling tracks.
public struct TimelinePlayheadView: View {
    private let space: TimelineCoordinateSpace
    private let playheadMs: Double
    private let totalHeight: CGFloat
    private let viewportWidth: CGFloat?
    private let scrollOffsetX: CGFloat
    private let onSeek: (Double) -> Void

    public init(
        space: TimelineCoordinateSpace,
        playheadMs: Double,
        totalHeight: CGFloat,
        viewportWidth: CGFloat? = nil,
        scrollOffsetX: CGFloat = 0,
        onSeek: @escaping (Double) -> Void
    ) {
        self.space = space
        self.playheadMs = playheadMs
        self.totalHeight = totalHeight
        self.viewportWidth = viewportWidth
        self.scrollOffsetX = scrollOffsetX
        self.onSeek = onSeek
    }

    public var body: some View {
        let visibleWidth = viewportWidth ?? space.contentWidth
        let clampedScrollX = min(max(0, scrollOffsetX), max(0, space.contentWidth - visibleWidth))
        let x = space.x(forPlaybackMs: playheadMs) - clampedScrollX
        let knobSize = LayoutTokens.Editor.playheadKnobSize
        let isVisible = x >= -2 && x <= visibleWidth + 2

        if isVisible {
            ZStack(alignment: .top) {
                Rectangle()
                    .fill(ColorTokens.accentPrimary)
                    .frame(width: LayoutTokens.Editor.playheadWidth, height: max(0, totalHeight))
                    .allowsHitTesting(false)

                RoundedRectangle(cornerRadius: RadiusTokens.xs * 0.5, style: .continuous)
                    .fill(ColorTokens.accentPrimary)
                    .frame(width: knobSize, height: knobSize)
                    .shadow(color: ColorTokens.shadowControl, radius: 2, y: 1)
                    .padding(.top, SpacingTokens.xxs)
                    .contentShape(.rect.inset(by: -SpacingTokens.xs))
                    .kairoCursor(.pointingHand)
                    .gesture(
                        DragGesture(minimumDistance: 0, coordinateSpace: .named("timelineViewport"))
                            .onChanged { gesture in
                                onSeek(space.playbackMs(forX: gesture.location.x + clampedScrollX))
                            }
                    )
            }
            .frame(width: knobSize + SpacingTokens.sm, height: max(0, totalHeight), alignment: .top)
            .position(x: x, y: max(0, totalHeight) * 0.5)
        }
    }
}
