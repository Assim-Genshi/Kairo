import SwiftUI
import KairoDesignSystem

/// Draggable vertical playhead indicator spanning the timeline ruler and all tracks.
public struct TimelinePlayheadView: View {
    private let space: TimelineCoordinateSpace
    private let playheadMs: Double
    private let totalHeight: CGFloat
    private let onSeek: (Double) -> Void

    public init(
        space: TimelineCoordinateSpace,
        playheadMs: Double,
        totalHeight: CGFloat,
        onSeek: @escaping (Double) -> Void
    ) {
        self.space = space
        self.playheadMs = playheadMs
        self.totalHeight = totalHeight
        self.onSeek = onSeek
    }

    public var body: some View {
        let x = space.x(forPlaybackMs: playheadMs)
        let knobSize = LayoutTokens.Editor.playheadKnobSize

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
                    DragGesture(minimumDistance: 0, coordinateSpace: .named("timelineContent"))
                        .onChanged { gesture in
                            onSeek(space.playbackMs(forX: gesture.location.x))
                        }
                )
        }
        .frame(width: knobSize + SpacingTokens.sm, height: max(0, totalHeight), alignment: .top)
        .position(x: x, y: max(0, totalHeight) * 0.5)
    }
}
