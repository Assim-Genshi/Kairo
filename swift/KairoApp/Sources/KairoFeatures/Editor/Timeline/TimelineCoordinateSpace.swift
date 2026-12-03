import CoreGraphics
import Foundation
import KairoKit

/// Pure coordinate projection and drag-snapshot trim math between timeline pixels,
/// playback milliseconds, and source recording milliseconds.
public struct TimelineCoordinateSpace: Equatable, Sendable {
    public let durationMs: Double
    public let contentWidth: CGFloat
    public let links: [TimeMapLinkDto]

    public init(durationMs: Double, contentWidth: CGFloat, links: [TimeMapLinkDto]) {
        self.durationMs = max(1.0, durationMs)
        self.contentWidth = max(1.0, contentWidth)
        self.links = links
    }

    public var pixelsPerMs: CGFloat {
        contentWidth / CGFloat(durationMs)
    }

    public func x(forPlaybackMs ms: Double) -> CGFloat {
        let clamped = min(max(ms, 0), durationMs)
        return CGFloat(clamped / durationMs) * contentWidth
    }

    public func playbackMs(forX x: CGFloat) -> Double {
        let fraction = min(max(Double(x / contentWidth), 0), 1)
        return fraction * durationMs
    }

    public func playbackMs(forDeltaX deltaX: CGFloat) -> Double {
        Double(deltaX / contentWidth) * durationMs
    }

    /// Projects a source timestamp to the nearest playback timestamp using Rust's `TimeMapLinkDto` segments.
    public func playbackMs(forSourceMs sourceMs: Double) -> Double {
        guard !links.isEmpty else {
            return min(max(sourceMs, 0), durationMs)
        }
        for link in links {
            if sourceMs >= link.srcStart && sourceMs <= link.srcEnd {
                let speed = max(link.speed, 0.05)
                return link.pbStart + (sourceMs - link.srcStart) / speed
            }
            if sourceMs < link.srcStart {
                return link.pbStart
            }
        }
        return links.last?.pbEnd ?? durationMs
    }

    /// Projects a playback timestamp back to source milliseconds.
    public func sourceMs(forPlaybackMs playbackMs: Double) -> Double {
        guard !links.isEmpty else {
            return min(max(playbackMs, 0), durationMs)
        }
        for link in links {
            if playbackMs >= link.pbStart && playbackMs <= link.pbEnd {
                return link.srcStart + (playbackMs - link.pbStart) * max(link.speed, 0.05)
            }
            if playbackMs < link.pbStart {
                return link.srcStart
            }
        }
        return links.last?.srcEnd ?? durationMs
    }

    /// Projects a source range `[srcStart, srcEnd]` into visible playback milliseconds.
    public func playbackRange(sourceStart: Double, sourceEnd: Double) -> (start: Double, end: Double)? {
        guard sourceEnd > sourceStart else { return nil }
        let pbStart = playbackMs(forSourceMs: sourceStart)
        let pbEnd = playbackMs(forSourceMs: sourceEnd)
        guard pbEnd - pbStart >= 1.0 else { return nil }
        return (pbStart, pbEnd)
    }

    /// Computes legal source-time trim bounds for `slices[index]` so clips never overlap
    /// neighbors or extend past `[0, sourceDurationMs]`.
    public static func sliceTrimBounds(
        at index: Int,
        in slices: [KairoSlice],
        sourceDurationMs: Double
    ) -> ClosedRange<Double> {
        let minStart = index > 0 ? slices[index - 1].end : 0.0
        let maxEnd = index + 1 < slices.count ? slices[index + 1].start : max(sourceDurationMs, slices[index].end)
        return minStart...max(minStart, maxEnd)
    }

    public enum TrimEdge: Sendable {
        case left
        case right
    }

    /// Snapshot-based trim calculation (drag-start values + cumulative delta) preventing jitter or drift.
    public static func trimmedRange(
        initialStart: Double,
        initialEnd: Double,
        edge: TrimEdge,
        deltaMs: Double,
        bounds: ClosedRange<Double>,
        minLengthMs: Double
    ) -> (start: Double, end: Double) {
        switch edge {
        case .left:
            let maxStart = initialEnd - minLengthMs
            let nextStart = min(max(initialStart + deltaMs, bounds.lowerBound), maxStart)
            return (nextStart, initialEnd)
        case .right:
            let minEnd = initialStart + minLengthMs
            let nextEnd = max(min(initialEnd + deltaMs, bounds.upperBound), minEnd)
            return (initialStart, nextEnd)
        }
    }

    /// Snapshot-based body move clamped cleanly to `bounds`.
    public static func movedRange(
        initialStart: Double,
        initialEnd: Double,
        deltaMs: Double,
        bounds: ClosedRange<Double>
    ) -> (start: Double, end: Double) {
        let length = max(0, initialEnd - initialStart)
        let maxStart = max(bounds.lowerBound, bounds.upperBound - length)
        let nextStart = min(max(initialStart + deltaMs, bounds.lowerBound), maxStart)
        return (nextStart, nextStart + length)
    }
}
