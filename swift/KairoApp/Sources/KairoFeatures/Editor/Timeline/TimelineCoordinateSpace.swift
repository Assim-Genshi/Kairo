import CoreGraphics
import Foundation
import KairoDesignSystem
import KairoKit

/// Pure coordinate projection and drag-snapshot trim/move math between timeline pixels,
/// playback milliseconds, timeline canvas duration (with +20% trailing headroom), and source milliseconds.
public struct TimelineCoordinateSpace: Equatable, Sendable {
    public struct ClipVisualFrame: Equatable, Sendable {
        public let x: CGFloat
        public let width: CGFloat
    }

    /// Actual edited video playback duration in milliseconds.
    public let durationMs: Double
    /// Total horizontal timeline span in milliseconds (`>= durationMs`, including trailing headroom).
    public let timelineDurationMs: Double
    public let contentWidth: CGFloat
    public let links: [TimeMapLinkDto]

    public init(
        durationMs: Double,
        timelineDurationMs: Double? = nil,
        contentWidth: CGFloat,
        links: [TimeMapLinkDto]
    ) {
        let safeDuration = max(1.0, durationMs)
        self.durationMs = safeDuration
        self.timelineDurationMs = max(safeDuration, timelineDurationMs ?? safeDuration)
        self.contentWidth = max(1.0, contentWidth)
        self.links = links
    }

    /// Computes the default pro-timeline canvas duration: always at least +20% past the video
    /// duration and floored at `minDurationMs` so short recordings remain comfortable to edit.
    public static func defaultTimelineDurationMs(
        forPlaybackMs playbackDurationMs: Double,
        headroomRatio: Double = LayoutTokens.Editor.timelineTrailingHeadroomRatio,
        minDurationMs: Double = LayoutTokens.Editor.timelineMinDurationMs
    ) -> Double {
        let safePlayback = max(1.0, playbackDurationMs)
        return max(safePlayback * (1.0 + max(0, headroomRatio)), minDurationMs)
    }

    public var pixelsPerMs: CGFloat {
        contentWidth / CGFloat(timelineDurationMs)
    }

    /// Pixel width of the active video playback span (`0...durationMs`).
    public var playbackWidth: CGFloat {
        x(forPlaybackMs: durationMs)
    }

    public func x(forPlaybackMs ms: Double) -> CGFloat {
        let clamped = min(max(ms, 0), timelineDurationMs)
        return CGFloat(clamped / timelineDurationMs) * contentWidth
    }

    /// Converts a pixel x-position into a valid playback timestamp clamped to `0...durationMs`.
    public func playbackMs(forX x: CGFloat) -> Double {
        let fraction = min(max(Double(x / contentWidth), 0), 1)
        return min(fraction * timelineDurationMs, durationMs)
    }

    public func playbackMs(forDeltaX deltaX: CGFloat) -> Double {
        Double(deltaX / contentWidth) * timelineDurationMs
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

    /// Projects a normal-speed voice-over (`sourceStart` anchored in source time, `durationMs`
    /// played at 1× playback speed) into visible playback milliseconds, matching `kairo-engine`'s
    /// audio mixer so voice-overs keep constant playback width across cuts and speed ramps.
    public func voiceOverPlaybackRange(
        sourceStart: Double,
        durationMs voiceOverDurationMs: Double
    ) -> (start: Double, end: Double)? {
        guard voiceOverDurationMs > 0 else { return nil }
        let pbStart = playbackMs(forSourceMs: sourceStart)
        let pbEnd = min(durationMs, pbStart + voiceOverDurationMs)
        guard pbEnd - pbStart >= 1.0 else { return nil }
        return (pbStart, pbEnd)
    }

    /// Moves a normal-speed voice-over along the visible playback timeline by `deltaPlaybackMs`
    /// and returns the new source-time anchor without shrinking or hiding it at cuts or ends.
    public func movedVoiceOverSourceStart(
        initialPlaybackStart: Double,
        durationMs voiceOverDurationMs: Double,
        deltaPlaybackMs: Double,
        snapTargetsPb: [Double] = [],
        snapEnabled: Bool = false
    ) -> (sourceStart: Double, snappedPlaybackMs: Double?) {
        let visibleDuration = min(max(0.0, voiceOverDurationMs), durationMs)
        let maxPbStart = max(0.0, durationMs - visibleDuration)
        var nextPbStart = min(max(initialPlaybackStart + deltaPlaybackMs, 0.0), maxPbStart)
        var snappedGuide: Double?

        if snapEnabled, !snapTargetsPb.isEmpty {
            let leadSnap = TimelineSnapEngine.snap(
                candidateMs: nextPbStart,
                targetsMs: snapTargetsPb,
                in: self,
                thresholdPx: LayoutTokens.Editor.timelineSnapThresholdPx
            )
            let tailSnap = TimelineSnapEngine.snap(
                candidateMs: nextPbStart + visibleDuration,
                targetsMs: snapTargetsPb,
                in: self,
                thresholdPx: LayoutTokens.Editor.timelineSnapThresholdPx
            )
            let leadDist = leadSnap.didSnap ? abs(leadSnap.valueMs - nextPbStart) : .infinity
            let tailDist = tailSnap.didSnap ? abs(tailSnap.valueMs - (nextPbStart + visibleDuration)) : .infinity
            if leadDist <= tailDist, leadSnap.didSnap {
                nextPbStart = min(max(leadSnap.valueMs, 0.0), maxPbStart)
                snappedGuide = leadSnap.valueMs
            } else if tailSnap.didSnap {
                nextPbStart = min(max(tailSnap.valueMs - visibleDuration, 0.0), maxPbStart)
                snappedGuide = tailSnap.valueMs
            }
        }

        return (sourceMs(forPlaybackMs: nextPbStart), snappedGuide)
    }

    /// Computes a purely visual frame for a video clip block that leaves `seamGap` between adjacent
    /// clips so circular cursor-transition badges sit cleanly in the gap without creating a real
    /// time gap in playback or blocking adjacent trim handles.
    public static func videoClipVisualFrame(
        sliceIndex: Int,
        sliceCount: Int,
        rawXStart: CGFloat,
        rawXEnd: CGFloat,
        seamGap: CGFloat = LayoutTokens.Editor.timelineClipSeamGap,
        minVisibleWidth: CGFloat = LayoutTokens.Editor.timelineBlockMinWidth
    ) -> ClipVisualFrame {
        let rawWidth = max(minVisibleWidth, rawXEnd - rawXStart)
        let hasLeadingSeam = sliceIndex > 0
        let hasTrailingSeam = sliceIndex + 1 < sliceCount
        let seamSides: CGFloat = (hasLeadingSeam ? 1 : 0) + (hasTrailingSeam ? 1 : 0)
        guard seamSides > 0, seamGap > 0 else {
            return ClipVisualFrame(x: rawXStart, width: rawWidth)
        }
        let desiredHalfGap = seamGap * 0.5
        let maxInsetPerSide = max(0, (rawWidth - minVisibleWidth) / seamSides)
        let inset = min(desiredHalfGap, maxInsetPerSide)
        let leadingInset = hasLeadingSeam ? inset : 0
        let trailingInset = hasTrailingSeam ? inset : 0
        return ClipVisualFrame(
            x: rawXStart + leadingInset,
            width: max(minVisibleWidth, rawWidth - leadingInset - trailingInset)
        )
    }

    /// Computes legal source-time trim bounds for `slices[index]` (sorting safely by start time)
    /// so clips never overlap neighbors or extend past `[0, sourceDurationMs]`.
    public static func sliceTrimBounds(
        at index: Int,
        in slices: [KairoSlice],
        sourceDurationMs: Double
    ) -> ClosedRange<Double> {
        guard slices.indices.contains(index) else { return 0...max(0, sourceDurationMs) }
        let targetID = slices[index].id
        let ordered = slices.sorted {
            if $0.start != $1.start { return $0.start < $1.start }
            return $0.id < $1.id
        }
        guard let orderedIndex = ordered.firstIndex(where: { $0.id == targetID }) else {
            return 0...max(0, sourceDurationMs)
        }
        let minStart = orderedIndex > 0 ? ordered[orderedIndex - 1].end : 0.0
        let maxEnd = orderedIndex + 1 < ordered.count
            ? ordered[orderedIndex + 1].start
            : max(sourceDurationMs, ordered[orderedIndex].end)
        return minStart...max(minStart, maxEnd)
    }

    /// Computes legal non-overlapping playback bounds `[minPb, maxPb]` for a block on a
    /// single-lane track (such as Zoom or Camera Layout), given all sibling blocks' playback ranges.
    public static func singleLanePlaybackBounds(
        forPlaybackRange target: (start: Double, end: Double),
        otherRanges: [(start: Double, end: Double)],
        durationMs: Double
    ) -> ClosedRange<Double> {
        let mid = (target.start + target.end) * 0.5
        var lower = 0.0
        var upper = max(0.0, durationMs)
        for other in otherRanges {
            let otherMid = (other.start + other.end) * 0.5
            if otherMid <= mid {
                lower = max(lower, min(other.end, target.start))
            } else {
                upper = min(upper, max(other.start, target.end))
            }
        }
        return min(lower, upper)...max(lower, upper)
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
            let maxStart = max(bounds.lowerBound, initialEnd - minLengthMs)
            let nextStart = min(max(initialStart + deltaMs, bounds.lowerBound), maxStart)
            return (nextStart, initialEnd)
        case .right:
            let minEnd = min(bounds.upperBound, initialStart + minLengthMs)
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

    /// Moves a range in visible playback coordinates by `deltaPlaybackMs` (with optional neighbor
    /// clamping and magnetic snapping) and maps back to source time. Preserves exact playback width
    /// across cuts, trimmed clip boundaries, and speed ramps so moving never scales or hides a block.
    public func movedSourceRange(
        initialPlaybackStart: Double,
        initialPlaybackEnd: Double,
        deltaPlaybackMs: Double,
        playbackBounds: ClosedRange<Double>? = nil,
        snapTargetsPb: [Double] = [],
        snapEnabled: Bool = false
    ) -> (start: Double, end: Double, snappedPlaybackMs: Double?) {
        let bounds = playbackBounds ?? (0.0...durationMs)
        let availableBoundsLength = max(1.0, bounds.upperBound - bounds.lowerBound)
        let pbLength = max(1.0, min(initialPlaybackEnd - initialPlaybackStart, availableBoundsLength))
        let maxPbStart = max(bounds.lowerBound, bounds.upperBound - pbLength)
        var nextPbStart = min(max(initialPlaybackStart + deltaPlaybackMs, bounds.lowerBound), maxPbStart)
        var snappedGuide: Double?

        if snapEnabled, !snapTargetsPb.isEmpty {
            let leadSnap = TimelineSnapEngine.snap(
                candidateMs: nextPbStart,
                targetsMs: snapTargetsPb,
                in: self,
                thresholdPx: LayoutTokens.Editor.timelineSnapThresholdPx
            )
            let tailSnap = TimelineSnapEngine.snap(
                candidateMs: nextPbStart + pbLength,
                targetsMs: snapTargetsPb,
                in: self,
                thresholdPx: LayoutTokens.Editor.timelineSnapThresholdPx
            )
            let leadDist = leadSnap.didSnap ? abs(leadSnap.valueMs - nextPbStart) : .infinity
            let tailDist = tailSnap.didSnap ? abs(tailSnap.valueMs - (nextPbStart + pbLength)) : .infinity
            if leadDist <= tailDist, leadSnap.didSnap {
                nextPbStart = min(max(leadSnap.valueMs, bounds.lowerBound), maxPbStart)
                snappedGuide = leadSnap.valueMs
            } else if tailSnap.didSnap {
                nextPbStart = min(max(tailSnap.valueMs - pbLength, bounds.lowerBound), maxPbStart)
                snappedGuide = tailSnap.valueMs
            }
        }

        let nextPbEnd = nextPbStart + pbLength
        let nextSrcStart = sourceMs(forPlaybackMs: nextPbStart)
        let nextSrcEnd = max(nextSrcStart, sourceMs(forPlaybackMs: nextPbEnd))
        return (nextSrcStart, nextSrcEnd, snappedGuide)
    }

    /// Trims one edge of a source range in visible playback coordinates so the dragged handle
    /// tracks the pointer 1:1 across speed ramps, respects neighbor bounds, and enforces minimum
    /// duration in BOTH visible playback time and source time (never collapsing to a sliver at cuts).
    public func trimmedSourceRange(
        initialSourceStart: Double,
        initialSourceEnd: Double,
        initialPlaybackStart: Double,
        initialPlaybackEnd: Double,
        edge: TrimEdge,
        deltaPlaybackMs: Double,
        minSourceLengthMs: Double,
        minPlaybackLengthMs: Double? = nil,
        playbackBounds: ClosedRange<Double>? = nil,
        snapTargetsPb: [Double] = [],
        snapEnabled: Bool = false
    ) -> (start: Double, end: Double, snappedPlaybackMs: Double?) {
        let bounds = playbackBounds ?? (0.0...durationMs)
        let effectiveMinPb = min(
            minPlaybackLengthMs ?? minSourceLengthMs,
            max(1.0, initialPlaybackEnd - initialPlaybackStart)
        )
        let minSrcBound = sourceMs(forPlaybackMs: bounds.lowerBound)
        let maxSrcBound = sourceMs(forPlaybackMs: bounds.upperBound)
        var snappedGuide: Double?

        switch edge {
        case .left:
            let maxPbStart = max(bounds.lowerBound, initialPlaybackEnd - effectiveMinPb)
            var candidatePbStart = min(max(initialPlaybackStart + deltaPlaybackMs, bounds.lowerBound), maxPbStart)
            if snapEnabled, !snapTargetsPb.isEmpty {
                let snapped = TimelineSnapEngine.snap(
                    candidateMs: candidatePbStart,
                    targetsMs: snapTargetsPb,
                    in: self,
                    thresholdPx: LayoutTokens.Editor.timelineSnapThresholdPx
                )
                if snapped.didSnap {
                    candidatePbStart = min(max(snapped.valueMs, bounds.lowerBound), maxPbStart)
                    snappedGuide = snapped.valueMs
                }
            }
            let candidateSrcStart = sourceMs(forPlaybackMs: candidatePbStart)
            let upper = max(minSrcBound, initialSourceEnd - minSourceLengthMs)
            let nextSrcStart = min(max(candidateSrcStart, minSrcBound), upper)
            return (nextSrcStart, initialSourceEnd, snappedGuide)

        case .right:
            let minPbEnd = min(bounds.upperBound, initialPlaybackStart + effectiveMinPb)
            var candidatePbEnd = max(min(initialPlaybackEnd + deltaPlaybackMs, bounds.upperBound), minPbEnd)
            if snapEnabled, !snapTargetsPb.isEmpty {
                let snapped = TimelineSnapEngine.snap(
                    candidateMs: candidatePbEnd,
                    targetsMs: snapTargetsPb,
                    in: self,
                    thresholdPx: LayoutTokens.Editor.timelineSnapThresholdPx
                )
                if snapped.didSnap {
                    candidatePbEnd = max(min(snapped.valueMs, bounds.upperBound), minPbEnd)
                    snappedGuide = snapped.valueMs
                }
            }
            let candidateSrcEnd = sourceMs(forPlaybackMs: candidatePbEnd)
            let lower = min(maxSrcBound, initialSourceStart + minSourceLengthMs)
            let nextSrcEnd = max(min(candidateSrcEnd, maxSrcBound), lower)
            return (initialSourceStart, nextSrcEnd, snappedGuide)
        }
    }
}
