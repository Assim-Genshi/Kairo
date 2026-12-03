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
        let initialStart: Double
        let initialEnd: Double
    }

    public init(model: EditorModel, space: TimelineCoordinateSpace) {
        self.model = model
        self.space = space
    }

    public var body: some View {
        let trackHeight = TimelineTrackStyle.layout.rowHeight
        let blockHeight = trackHeight - SpacingTokens.sm

        ZStack(alignment: .leading) {
            ColorTokens.primary

            ForEach(model.project.timeline.layouts) { layout in
                if let range = space.playbackRange(sourceStart: layout.start, sourceEnd: layout.end) {
                    let xStart = space.x(forPlaybackMs: range.start)
                    let xEnd = space.x(forPlaybackMs: range.end)
                    let width = max(LayoutTokens.Editor.timelineBlockMinWidth, xEnd - xStart)

                    TimelineTrackBlockView(
                        accentColor: TimelineTrackStyle.layout.accentColor,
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
                        onMoveChanged: { dx in
                            moveLayout(id: layout.id, translationX: dx)
                        },
                        onMoveEnded: {
                            dragSnapshot = nil
                        },
                        onTrimLeftChanged: { dx in
                            trimLayout(id: layout.id, edge: .left, translationX: dx)
                        },
                        onTrimLeftEnded: {
                            dragSnapshot = nil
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
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ColorTokens.borderPrimary)
                .frame(height: BorderTokens.hairlineBorder)
        }
    }

    private func ensureSnapshot(for id: UInt64) -> RangeSnapshot? {
        if let dragSnapshot, dragSnapshot.id == id {
            return dragSnapshot
        }
        guard let item = model.project.timeline.layouts.first(where: { $0.id == id }) else { return nil }
        let snap = RangeSnapshot(id: id, initialStart: item.start, initialEnd: item.end)
        dragSnapshot = snap
        return snap
    }

    private func moveLayout(id: UInt64, translationX: CGFloat) {
        guard let snap = ensureSnapshot(for: id) else { return }
        let deltaMs = space.playbackMs(forDeltaX: translationX)
        let moved = TimelineCoordinateSpace.movedRange(
            initialStart: snap.initialStart,
            initialEnd: snap.initialEnd,
            deltaMs: deltaMs,
            bounds: 0...model.sourceDurationMs
        )
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.layouts.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.layouts[idx].start = moved.start
            draft.timeline.layouts[idx].end = moved.end
        }
    }

    private func trimLayout(id: UInt64, edge: TimelineCoordinateSpace.TrimEdge, translationX: CGFloat) {
        guard let snap = ensureSnapshot(for: id) else { return }
        let deltaMs = space.playbackMs(forDeltaX: translationX)
        let trimmed = TimelineCoordinateSpace.trimmedRange(
            initialStart: snap.initialStart,
            initialEnd: snap.initialEnd,
            edge: edge,
            deltaMs: deltaMs,
            bounds: 0...model.sourceDurationMs,
            minLengthMs: 400.0
        )
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.layouts.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.layouts[idx].start = trimmed.start
            draft.timeline.layouts[idx].end = trimmed.end
        }
    }
}
