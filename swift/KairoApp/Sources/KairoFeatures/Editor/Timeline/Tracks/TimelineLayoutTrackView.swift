import SwiftUI
import KairoDesignSystem
import KairoKit

/// Camera layout override track (Both / Screen Only / Camera Only), visible when the recording has a camera track.
public struct TimelineLayoutTrackView: View {
    private let model: EditorModel
    private let space: TimelineCoordinateSpace

    @State private var dragSnapshot: RangeSnapshot?

    private struct RangeSnapshot {
        let id: UInt64
        let initialSourceStart: Double
        let initialSourceEnd: Double
        let initialPlaybackStart: Double
        let initialPlaybackEnd: Double
    }

    public init(model: EditorModel, space: TimelineCoordinateSpace) {
        self.model = model
        self.space = space
    }

    public var body: some View {
        let trackHeight = TimelineTrackStyle.layout.rowHeight
        let blockHeight = trackHeight - SpacingTokens.sm

        ZStack(alignment: .leading) {
            Color.clear

            TimelineTrackLaneBackgroundView(
                trackAccent: TimelineTrackStyle.layout.accentColor,
                width: space.contentWidth,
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
                            dragSnapshot = nil
                        },
                        onTrimLeftBegan: {
                            beginDrag(for: layout.id)
                        },
                        onTrimLeftChanged: { dx in
                            trimLayout(id: layout.id, edge: .left, translationX: dx)
                        },
                        onTrimLeftEnded: {
                            dragSnapshot = nil
                        },
                        onTrimRightBegan: {
                            beginDrag(for: layout.id)
                        },
                        onTrimRightChanged: { dx in
                            trimLayout(id: layout.id, edge: .right, translationX: dx)
                        },
                        onTrimRightEnded: {
                            dragSnapshot = nil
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
        dragSnapshot = RangeSnapshot(
            id: id,
            initialSourceStart: item.start,
            initialSourceEnd: item.end,
            initialPlaybackStart: pb.start,
            initialPlaybackEnd: pb.end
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
        let moved = space.movedSourceRange(
            initialPlaybackStart: snap.initialPlaybackStart,
            initialPlaybackEnd: snap.initialPlaybackEnd,
            deltaPlaybackMs: deltaPbMs
        )
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.layouts.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.layouts[idx].start = moved.start
            draft.timeline.layouts[idx].end = moved.end
        }
    }

    private func trimLayout(id: UInt64, edge: TimelineCoordinateSpace.TrimEdge, translationX: CGFloat) {
        guard let snap = currentSnapshot(for: id) else { return }
        let deltaPbMs = space.playbackMs(forDeltaX: translationX)
        let trimmed = space.trimmedSourceRange(
            initialSourceStart: snap.initialSourceStart,
            initialSourceEnd: snap.initialSourceEnd,
            initialPlaybackStart: snap.initialPlaybackStart,
            initialPlaybackEnd: snap.initialPlaybackEnd,
            edge: edge,
            deltaPlaybackMs: deltaPbMs,
            minSourceLengthMs: 400.0
        )
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.layouts.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.layouts[idx].start = trimmed.start
            draft.timeline.layouts[idx].end = trimmed.end
        }
    }
}
