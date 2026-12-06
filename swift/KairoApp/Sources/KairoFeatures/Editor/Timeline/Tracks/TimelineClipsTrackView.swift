import SwiftUI
import KairoDesignSystem
import KairoKit

/// Main video clip track supporting source-bound edge trimming (auto-materializing implicit slices),
/// lazy background first-frame thumbnails, deferred audio rebuild during drag, and interactive
/// cursor-transition pills on cut seams.
public struct TimelineClipsTrackView: View {
    private let model: EditorModel
    private let space: TimelineCoordinateSpace

    @State private var trimSnapshot: TrimSnapshot?

    private struct TrimSnapshot {
        let sliceID: UInt64
        let initialStart: Double
        let initialEnd: Double
        let speed: Double
        let bounds: ClosedRange<Double>
    }

    public init(model: EditorModel, space: TimelineCoordinateSpace) {
        self.model = model
        self.space = space
    }

    private var screenAspectRatio: CGFloat {
        let screen = model.recording.meta.screen
        guard screen.width > 0, screen.height > 0 else {
            return 16.0 / 9.0
        }
        return CGFloat(screen.width) / CGFloat(screen.height)
    }

    public var body: some View {
        let trackHeight = TimelineTrackStyle.clips.rowHeight
        let blockHeight = trackHeight - SpacingTokens.sm
        let slices = model.project.timeline.slices
        let aspectRatio = screenAspectRatio

        ZStack(alignment: .leading) {
            Color.clear

            TimelineTrackLaneBackgroundView(
                neutralWidth: space.contentWidth,
                height: blockHeight
            )

            if slices.isEmpty {
                // Implicit full-recording clip — dragging either edge materializes slices[0] automatically.
                TimelineClipBlockView(
                    title: "Full Clip",
                    subtitle: EditorTimecodeFormatter.compactDuration(ms: model.durationMs),
                    width: space.contentWidth,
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
                    onTrimLeftChanged: { dx in
                        trimImplicitSlice(edge: .left, translationX: dx)
                    },
                    onTrimLeftEnded: {
                        finishTrim()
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
                    let xStart = space.x(forPlaybackMs: pbStart)
                    let xEnd = space.x(forPlaybackMs: pbEnd)
                    let width = max(LayoutTokens.Editor.timelineBlockMinWidth, xEnd - xStart)
                    // Keep the thumbnail steady while dragging the left edge; refresh on release.
                    let thumbnailSourceMs = trimSnapshot?.sliceID == slice.id
                        ? trimSnapshot!.initialStart
                        : slice.start

                    TimelineClipBlockView(
                        title: sliceTitle(index: index, slice: slice),
                        subtitle: EditorTimecodeFormatter.compactDuration(ms: slice.playbackLengthMs),
                        width: width,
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
                        onTrimLeftChanged: { dx in
                            trimSlice(id: slice.id, edge: .left, translationX: dx)
                        },
                        onTrimLeftEnded: {
                            finishTrim()
                        },
                        onTrimRightChanged: { dx in
                            trimSlice(id: slice.id, edge: .right, translationX: dx)
                        },
                        onTrimRightEnded: {
                            finishTrim()
                        }
                    )
                    .offset(x: xStart)
                }

                // Cut-seam cursor-transition badges between adjacent clips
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

    private func trimImplicitSlice(edge: TimelineCoordinateSpace.TrimEdge, translationX: CGFloat) {
        if trimSnapshot == nil {
            model.ensureSlicesMaterialized()
            guard let first = model.project.timeline.slices.first else { return }
            model.selection = .slice(first.id)
        }
        guard let first = model.project.timeline.slices.first else { return }
        trimSlice(id: first.id, edge: edge, translationX: translationX)
    }

    private func trimSlice(id: UInt64, edge: TimelineCoordinateSpace.TrimEdge, translationX: CGFloat) {
        let slices = model.project.timeline.slices
        guard let idx = slices.firstIndex(where: { $0.id == id }) else { return }

        if trimSnapshot == nil || trimSnapshot?.sliceID != id {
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
                speed: max(slice.speed, 0.05),
                bounds: bounds
            )
        }

        guard let snapshot = trimSnapshot else { return }
        let deltaPlaybackMs = space.playbackMs(forDeltaX: translationX)
        let deltaSourceMs = deltaPlaybackMs * snapshot.speed
        let result = TimelineCoordinateSpace.trimmedRange(
            initialStart: snapshot.initialStart,
            initialEnd: snapshot.initialEnd,
            edge: edge,
            deltaMs: deltaSourceMs,
            bounds: snapshot.bounds,
            minLengthMs: 120.0
        )

        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let sliceIndex = draft.timeline.slices.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.slices[sliceIndex].start = result.start
            draft.timeline.slices[sliceIndex].end = result.end
        }
    }

    private func finishTrim() {
        trimSnapshot = nil
        model.flushAudioRebuild()
    }
}
