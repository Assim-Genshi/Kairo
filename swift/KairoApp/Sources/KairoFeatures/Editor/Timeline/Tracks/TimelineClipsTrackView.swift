import AppKit
import SwiftUI
import KairoDesignSystem
import KairoKit

/// Main video clip track supporting source-bound edge trimming (auto-materializing implicit slices),
/// frozen timeline scale during trims, purely visual cut-seam gaps around circular transition pills,
/// lazy background first-frame thumbnails, and deferred audio rebuild during drag.
public struct TimelineClipsTrackView: View {
    private let model: EditorModel
    private let space: TimelineCoordinateSpace
    private let onTrimActiveChanged: (Bool) -> Void
    private let onSnapGuideChanged: (CGFloat?) -> Void

    @State private var trimSnapshot: TrimSnapshot?

    private struct TrimSnapshot {
        let sliceID: UInt64
        let initialStart: Double
        let initialEnd: Double
        let initialPbStart: Double
        let initialPbEnd: Double
        let speed: Double
        let bounds: ClosedRange<Double>
    }

    public init(
        model: EditorModel,
        space: TimelineCoordinateSpace,
        onTrimActiveChanged: @escaping (Bool) -> Void = { _ in },
        onSnapGuideChanged: @escaping (CGFloat?) -> Void = { _ in }
    ) {
        self.model = model
        self.space = space
        self.onTrimActiveChanged = onTrimActiveChanged
        self.onSnapGuideChanged = onSnapGuideChanged
    }

    private var screenAspectRatio: CGFloat {
        let screen = model.recording.meta.screen
        guard screen.width > 0, screen.height > 0 else {
            return 16.0 / 9.0
        }
        return CGFloat(screen.width) / CGFloat(screen.height)
    }

    private var orderedSlices: [KairoSlice] {
        model.project.timeline.slices.sorted {
            if $0.start != $1.start { return $0.start < $1.start }
            return $0.id < $1.id
        }
    }

    public var body: some View {
        let trackHeight = TimelineTrackStyle.clips.rowHeight
        let blockHeight = trackHeight - SpacingTokens.sm
        let slices = orderedSlices
        let aspectRatio = screenAspectRatio

        ZStack(alignment: .leading) {
            Color.clear

            TimelineTrackLaneBackgroundView(
                width: space.playbackWidth,
                height: blockHeight
            )

            if slices.isEmpty {
                // Implicit full-recording clip — dragging either edge materializes slices[0] automatically.
                TimelineClipBlockView(
                    title: "Full Clip",
                    subtitle: EditorTimecodeFormatter.compactDuration(ms: model.durationMs),
                    width: space.playbackWidth,
                    height: blockHeight,
                    thumbnailSourceMs: 0,
                    thumbnailAspectRatio: aspectRatio,
                    thumbnailLoader: model.clipThumbnailLoader,
                    isSelected: false,
                    allowsTrimLeft: true,
                    allowsTrimRight: true,
                    onSelect: {
                        model.ensureSlicesMaterialized()
                        if let first = model.project.timeline.slices.first {
                            model.selection = .slice(first.id)
                        }
                    },
                    onTrimLeftBegan: {
                        beginImplicitTrim()
                    },
                    onTrimLeftChanged: { dx in
                        trimImplicitSlice(edge: .left, translationX: dx)
                    },
                    onTrimLeftEnded: {
                        finishTrim()
                    },
                    onTrimRightBegan: {
                        beginImplicitTrim()
                    },
                    onTrimRightChanged: { dx in
                        trimImplicitSlice(edge: .right, translationX: dx)
                    },
                    onTrimRightEnded: {
                        finishTrim()
                    }
                )
                .offset(x: 0)
            } else {
                ForEach(Array(slices.enumerated()), id: \.element.id) { index, slice in
                    let pbStart = space.playbackMs(forSourceMs: slice.start)
                    let pbEnd = space.playbackMs(forSourceMs: slice.end)
                    let rawXStart = space.x(forPlaybackMs: pbStart)
                    let rawXEnd = space.x(forPlaybackMs: pbEnd)
                    let visual = TimelineCoordinateSpace.videoClipVisualFrame(
                        sliceIndex: index,
                        sliceCount: slices.count,
                        rawXStart: rawXStart,
                        rawXEnd: rawXEnd
                    )
                    // Keep the thumbnail steady while dragging the left edge; refresh on release.
                    let thumbnailSourceMs = trimSnapshot?.sliceID == slice.id
                        ? trimSnapshot!.initialStart
                        : slice.start

                    TimelineClipBlockView(
                        title: sliceTitle(index: index, slice: slice),
                        subtitle: EditorTimecodeFormatter.compactDuration(ms: slice.playbackLengthMs),
                        width: visual.width,
                        height: blockHeight,
                        thumbnailSourceMs: thumbnailSourceMs,
                        thumbnailAspectRatio: aspectRatio,
                        thumbnailLoader: model.clipThumbnailLoader,
                        isSelected: model.selection == .slice(slice.id),
                        allowsTrimLeft: true,
                        allowsTrimRight: true,
                        onSelect: {
                            model.selection = .slice(slice.id)
                        },
                        onTrimLeftBegan: {
                            beginTrim(for: slice.id)
                        },
                        onTrimLeftChanged: { dx in
                            trimSlice(id: slice.id, edge: .left, translationX: dx)
                        },
                        onTrimLeftEnded: {
                            finishTrim()
                        },
                        onTrimRightBegan: {
                            beginTrim(for: slice.id)
                        },
                        onTrimRightChanged: { dx in
                            trimSlice(id: slice.id, edge: .right, translationX: dx)
                        },
                        onTrimRightEnded: {
                            finishTrim()
                        }
                    )
                    .offset(x: visual.x)
                }

                // Circular cursor-transition badges centered cleanly inside the visual cut gap
                ForEach(Array(slices.enumerated().dropFirst()), id: \.element.id) { _, incoming in
                    let seamPb = space.playbackMs(forSourceMs: incoming.start)
                    let seamX = space.x(forPlaybackMs: seamPb)

                    TimelineCutSeamPillView(
                        transition: incoming.cursorTransition,
                        isSelected: model.selection == .cutSeam(incomingSliceID: incoming.id)
                    ) {
                        model.selection = .cutSeam(incomingSliceID: incoming.id)
                    }
                    .position(x: seamX, y: trackHeight * 0.5)
                    .zIndex(5)
                }
            }
        }
        .frame(width: space.contentWidth, height: trackHeight)
    }

    private func sliceTitle(index: Int, slice: KairoSlice) -> String {
        if abs(slice.speed - 1.0) > 0.05 {
            return String(format: "Clip %d · %.2g×", index + 1, slice.speed)
        }
        return "Clip \(index + 1)"
    }

    private func beginImplicitTrim() {
        model.ensureSlicesMaterialized()
        guard let first = orderedSlices.first else { return }
        model.selection = .slice(first.id)
        beginTrim(for: first.id)
    }

    private func beginTrim(for id: UInt64) {
        let slices = orderedSlices
        guard let idx = slices.firstIndex(where: { $0.id == id }) else {
            trimSnapshot = nil
            return
        }
        let slice = slices[idx]
        let bounds = TimelineCoordinateSpace.sliceTrimBounds(
            at: idx,
            in: slices,
            sourceDurationMs: model.sourceDurationMs
        )
        trimSnapshot = TrimSnapshot(
            sliceID: id,
            initialStart: slice.start,
            initialEnd: slice.end,
            initialPbStart: space.playbackMs(forSourceMs: slice.start),
            initialPbEnd: space.playbackMs(forSourceMs: slice.end),
            speed: max(slice.speed, 0.05),
            bounds: bounds
        )
        onTrimActiveChanged(true)
    }

    private func trimImplicitSlice(edge: TimelineCoordinateSpace.TrimEdge, translationX: CGFloat) {
        if trimSnapshot == nil {
            beginImplicitTrim()
        }
        guard let id = trimSnapshot?.sliceID else { return }
        trimSlice(id: id, edge: edge, translationX: translationX)
    }

    private func trimSlice(id: UInt64, edge: TimelineCoordinateSpace.TrimEdge, translationX: CGFloat) {
        if trimSnapshot == nil || trimSnapshot?.sliceID != id {
            beginTrim(for: id)
        }
        guard let snapshot = trimSnapshot else { return }

        var deltaPlaybackMs = space.playbackMs(forDeltaX: translationX)
        let snapEnabled = !NSEvent.modifierFlags.contains(.option)
        var snapGuideX: CGFloat?

        if snapEnabled {
            let candidatePb = (edge == .left ? snapshot.initialPbStart : snapshot.initialPbEnd) + deltaPlaybackMs
            let snapped = TimelineSnapEngine.snap(
                candidateMs: candidatePb,
                targetsMs: [model.playheadMs],
                in: space,
                thresholdPx: LayoutTokens.Editor.timelineSnapThresholdPx
            )
            if snapped.didSnap {
                deltaPlaybackMs = snapped.valueMs - (edge == .left ? snapshot.initialPbStart : snapshot.initialPbEnd)
                snapGuideX = space.x(forPlaybackMs: snapped.valueMs)
            }
        }
        onSnapGuideChanged(snapGuideX)

        let deltaSourceMs = deltaPlaybackMs * snapshot.speed
        let minSourceLen = max(
            LayoutTokens.Editor.timelineMinClipLengthMs,
            LayoutTokens.Editor.timelineMinClipLengthMs * snapshot.speed
        )
        let result = TimelineCoordinateSpace.trimmedRange(
            initialStart: snapshot.initialStart,
            initialEnd: snapshot.initialEnd,
            edge: edge,
            deltaMs: deltaSourceMs,
            bounds: snapshot.bounds,
            minLengthMs: minSourceLen
        )

        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let sliceIndex = draft.timeline.slices.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.slices[sliceIndex].start = result.start
            draft.timeline.slices[sliceIndex].end = result.end
        }
    }

    private func finishTrim() {
        trimSnapshot = nil
        onSnapGuideChanged(nil)
        onTrimActiveChanged(false)
        model.flushAudioRebuild()
    }
}
