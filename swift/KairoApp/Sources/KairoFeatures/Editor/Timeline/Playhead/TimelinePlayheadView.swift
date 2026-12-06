import SwiftUI
import KairoDesignSystem

/// Draggable vertical playhead indicator spanning the fixed timeline ruler and visible tracks.
/// Its rounded square thumb sits centered vertically inside the ruler pill with an embedded
/// `KairoDragHandle` six-dot grip and stays locked to horizontal scrolling via `scrollOffsetX`.
public struct TimelinePlayheadView: View {
    private let space: TimelineCoordinateSpace
    private let playheadMs: Double
    private let totalHeight: CGFloat
    private let viewportWidth: CGFloat?
    private let scrollOffsetX: CGFloat
    private let onSeek: (Double) -> Void

    @State private var isDragging = false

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
        let rulerHeight = LayoutTokens.Editor.timelineRulerHeight
        let knobSize = LayoutTokens.Editor.playheadKnobSize
        let knobCornerRadius = LayoutTokens.Editor.playheadKnobCornerRadius
        let knobTop = max(0, (rulerHeight - knobSize) * 0.5)
        let lineTop = rulerHeight * 0.5
        let lineHeight = max(0, totalHeight - lineTop)
        let isVisible = x >= -2 && x <= visibleWidth + 2

        if isVisible {
            ZStack(alignment: .top) {
                Rectangle()
                    .fill(ColorTokens.accentPrimary)
                    .frame(width: LayoutTokens.Editor.playheadWidth, height: lineHeight)
                    .padding(.top, lineTop)
                    .allowsHitTesting(false)

                ZStack {
                    RoundedRectangle(cornerRadius: knobCornerRadius, style: .continuous)
                        .fill(ColorTokens.accentPrimary)

                    KairoDragHandle(foregroundColor: Color.white.opacity(0.92))
                }
                .frame(width: knobSize, height: knobSize)
                .overlay {
                    RoundedRectangle(cornerRadius: knobCornerRadius, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.22), lineWidth: BorderTokens.hairlineBorder)
                        .allowsHitTesting(false)
                }
                .shadow(
                    color: ColorTokens.shadowControl,
                    radius: ShadowTokens.controlBlur,
                    y: ShadowTokens.controlOffsetY
                )
                .padding(.top, knobTop)
                .contentShape(.rect.inset(by: -SpacingTokens.xs))
                .kairoCursor(isDragging ? .closedHand : .openHand)
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .named("timelineViewport"))
                        .onChanged { gesture in
                            if !isDragging {
                                isDragging = true
                            }
                            onSeek(space.playbackMs(forX: gesture.location.x + clampedScrollX))
                        }
                        .onEnded { _ in
                            isDragging = false
                        }
                )
            }
            .frame(width: knobSize + SpacingTokens.sm, height: max(0, totalHeight), alignment: .top)
            .position(x: x, y: max(0, totalHeight) * 0.5)
        }
    }
}
