import CoreGraphics
import Foundation
import KairoDesignSystem

/// Resolved hover-ghost placement on a timeline track lane, sharing identical
/// source-time and pixel math between visual preview and click-to-insert.
public struct TimelineGhostPlacement: Equatable, Sendable {
    public static let defaultZoomDurationMs: Double = 2_500.0
    public static let defaultMaskDurationMs: Double = 3_000.0

    public let sourceStart: Double
    public let sourceEnd: Double
    public let xStart: CGFloat
    public let width: CGFloat
    public let lane: Int

    public init(
        sourceStart: Double,
        sourceEnd: Double,
        xStart: CGFloat,
        width: CGFloat,
        lane: Int = 0
    ) {
        self.sourceStart = sourceStart
        self.sourceEnd = sourceEnd
        self.xStart = xStart
        self.width = width
        self.lane = lane
    }

    /// Computes a non-overlapping ghost placement centered under `hoverX` within the
    /// enclosing free gap of `occupiedSourceRanges`. Returns `nil` when hovering over
    /// an existing block or when the available gap is narrower than `minLengthMs`.
    public static func resolve(
        hoverX: CGFloat,
        space: TimelineCoordinateSpace,
        sourceDurationMs: Double,
        occupiedSourceRanges: [(start: Double, end: Double)],
        defaultDurationMs: Double,
        minLengthMs: Double,
        lane: Int = 0
    ) -> TimelineGhostPlacement? {
        guard hoverX.isFinite, hoverX >= 0, hoverX <= space.playbackWidth else {
            return nil
        }
        guard sourceDurationMs >= minLengthMs else {
            return nil
        }

        // Suppress ghost whenever the pointer is over an existing block's visual footprint.
        for range in occupiedSourceRanges {
            guard let pb = space.playbackRange(sourceStart: range.start, sourceEnd: range.end) else {
                continue
            }
            let blockStartX = space.x(forPlaybackMs: pb.start)
            let blockEndX = max(
                blockStartX + LayoutTokens.Editor.timelineBlockMinWidth,
                space.x(forPlaybackMs: pb.end)
            )
            if hoverX >= blockStartX && hoverX <= blockEndX {
                return nil
            }
        }

        let centerPlaybackMs = space.playbackMs(forX: hoverX)
        let centerSourceMs = min(max(space.sourceMs(forPlaybackMs: centerPlaybackMs), 0), sourceDurationMs)

        var gapStart = 0.0
        var gapEnd = sourceDurationMs

        for range in occupiedSourceRanges {
            if range.start <= centerSourceMs && range.end >= centerSourceMs {
                return nil
            }
            if range.end <= centerSourceMs {
                gapStart = max(gapStart, range.end)
            }
            if range.start >= centerSourceMs {
                gapEnd = min(gapEnd, range.start)
            }
        }

        let available = gapEnd - gapStart
        guard available >= minLengthMs else {
            return nil
        }

        let duration = min(defaultDurationMs, available)
        let maxStart = gapEnd - duration
        let sourceStart = min(max(centerSourceMs - (duration * 0.5), gapStart), maxStart)
        let sourceEnd = sourceStart + duration

        guard let pb = space.playbackRange(sourceStart: sourceStart, sourceEnd: sourceEnd) else {
            return nil
        }

        let xStart = space.x(forPlaybackMs: pb.start)
        let xEnd = space.x(forPlaybackMs: pb.end)
        let width = max(LayoutTokens.Editor.timelineBlockMinWidth, xEnd - xStart)

        return TimelineGhostPlacement(
            sourceStart: sourceStart,
            sourceEnd: sourceEnd,
            xStart: xStart,
            width: width,
            lane: lane
        )
    }
}
