import AppKit
import SwiftUI
import KairoDesignSystem
import KairoKit

/// Camera layout override track (Both / Screen Only / Camera Only) supporting non-overlapping
/// single-lane body dragging, edge resizing, and magnetic snapping.
public struct TimelineLayoutTrackView: View {
    private let model: EditorModel
    private let space: TimelineCoordinateSpace
    private let onSnapGuideChanged: (CGFloat?) -> Void

    @State private var dragSnapshot: RangeSnapshot?

    private struct RangeSnapshot {
        let id: UInt64
        let initialSourceStart: Double
        let initialSourceEnd: Double
        let initialPlaybackStart: Double
        let initialPlaybackEnd: Double
        let playbackBounds: ClosedRange<Double>
        let snapTargetsPb: [Double]
    }

    public init(
        model: EditorModel,
        space: TimelineCoordinateSpace,
        onSnapGuideChanged: @escaping (CGFloat?) -> Void = { _ in }
    ) {
        self.model = model
        self.space = space
        self.onSnapGuideChanged = onSnapGuideChanged
    }

    public var body: some View {
        let trackHeight = TimelineTrackStyle.layout.rowHeight
        let blockHeight = trackHeight - SpacingTokens.sm

        ZStack(alignment: .leading) {
            Color.clear

            TimelineTrackLaneBackgroundView(
                width: space.playbackWidth,
                height: blockHeight
            )

            ForEach(model.project.timeline.layouts) { layout in
                if let range = space.playbackRange(sourceStart: layout.start, sourceEnd: layout.end) {
                    let xStart = space.x(forPlaybackMs: range.start)
                    let xEnd = space.x(forPlaybackMs: range.end)
                    let width = max(LayoutTokens.Editor.timelineBlockMinWidth, xEnd - xStart)

                    TimelineTrackBlockView(
                        accentColor: TimelineTrackStyle.layout.accentColor,
                        selectedBorderColor: TimelineTrackStyle.layout.selectedBorderColor,
                        title: layout.kind.label,
                        subtitle: EditorTimecodeFormatter.compactDuration(ms: layout.end - layout.start),
                        width: width,
                        height: blockHeight,
                        isSelected: model.selection == .layout(layout.id),
                        allowsMove: true,
                        allowsTrimLeft: true,
                        allowsTrimRight: true,
                        onSelect: {
                            model.selection = .layout(layout.id)
                        },
                        onMoveBegan: {
                            beginDrag(for: layout.id)
                        },
                        onMoveChanged: { dx in
                            moveLayout(id: layout.id, translationX: dx)
                        },
                        onMoveEnded: {
                            finishDrag()
                        },
                        onTrimLeftBegan: {
                            beginDrag(for: layout.id)
                        },
                        onTrimLeftChanged: { dx in
                            trimLayout(id: layout.id, edge: .left, translationX: dx)
                        },
                        onTrimLeftEnded: {
                            finishDrag()
                        },
                        onTrimRightBegan: {
                            beginDrag(for: layout.id)
                        },
                        onTrimRightChanged: { dx in
                            trimLayout(id: layout.id, edge: .right, translationX: dx)
                        },
                        onTrimRightEnded: {
                            finishDrag()
                        }
                    )
                    .offset(x: xStart)
                }
            }
        }
        .frame(width: space.contentWidth, height: trackHeight)
    }

    private func beginDrag(for id: UInt64) {
        guard let item = model.project.timeline.layouts.first(where: { $0.id == id }),
              let pb = space.playbackRange(sourceStart: item.start, sourceEnd: item.end)
        else {
            dragSnapshot = nil
            return
        }

        let siblingRanges = model.project.timeline.layouts
            .filter { $0.id != id }
            .compactMap { space.playbackRange(sourceStart: $0.start, sourceEnd: $0.end) }

        let bounds = TimelineCoordinateSpace.singleLanePlaybackBounds(
            forPlaybackRange: pb,
            otherRanges: siblingRanges,
            durationMs: space.durationMs
        )

        var snapTargets: [Double] = [0.0, space.durationMs, model.playheadMs]
        snapTargets.append(contentsOf: space.links.dropFirst().map(\.pbStart))
        for sibling in siblingRanges {
            snapTargets.append(sibling.start)
            snapTargets.append(sibling.end)
        }

        dragSnapshot = RangeSnapshot(
            id: id,
            initialSourceStart: item.start,
            initialSourceEnd: item.end,
            initialPlaybackStart: pb.start,
            initialPlaybackEnd: pb.end,
            playbackBounds: bounds,
            snapTargetsPb: snapTargets
        )
    }

    private func currentSnapshot(for id: UInt64) -> RangeSnapshot? {
        if let dragSnapshot, dragSnapshot.id == id {
            return dragSnapshot
        }
        beginDrag(for: id)
        return dragSnapshot
    }

    private func moveLayout(id: UInt64, translationX: CGFloat) {
        guard let snap = currentSnapshot(for: id) else { return }
        let deltaPbMs = space.playbackMs(forDeltaX: translationX)
        let snapEnabled = !NSEvent.modifierFlags.contains(.option)
        let moved = space.movedSourceRange(
            initialPlaybackStart: snap.initialPlaybackStart,
            initialPlaybackEnd: snap.initialPlaybackEnd,
            deltaPlaybackMs: deltaPbMs,
            playbackBounds: snap.playbackBounds,
            snapTargetsPb: snap.snapTargetsPb,
            snapEnabled: snapEnabled
        )
        onSnapGuideChanged(moved.snappedPlaybackMs.map(space.x(forPlaybackMs:)))
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.layouts.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.layouts[idx].start = moved.start
            draft.timeline.layouts[idx].end = moved.end
        }
    }

    private func trimLayout(id: UInt64, edge: TimelineCoordinateSpace.TrimEdge, translationX: CGFloat) {
        guard let snap = currentSnapshot(for: id) else { return }
        let deltaPbMs = space.playbackMs(forDeltaX: translationX)
        let snapEnabled = !NSEvent.modifierFlags.contains(.option)
        let trimmed = space.trimmedSourceRange(
            initialSourceStart: snap.initialSourceStart,
            initialSourceEnd: snap.initialSourceEnd,
            initialPlaybackStart: snap.initialPlaybackStart,
            initialPlaybackEnd: snap.initialPlaybackEnd,
            edge: edge,
            deltaPlaybackMs: deltaPbMs,
            minSourceLengthMs: LayoutTokens.Editor.timelineMinLayoutLengthMs,
            minPlaybackLengthMs: LayoutTokens.Editor.timelineMinLayoutLengthMs,
            playbackBounds: snap.playbackBounds,
            snapTargetsPb: snap.snapTargetsPb,
            snapEnabled: snapEnabled
        )
        onSnapGuideChanged(trimmed.snappedPlaybackMs.map(space.x(forPlaybackMs:)))
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.layouts.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.layouts[idx].start = trimmed.start
            draft.timeline.layouts[idx].end = trimmed.end
        }
    }

    private func finishDrag() {
        dragSnapshot = nil
        onSnapGuideChanged(nil)
    }
}
