import SwiftUI
import KairoDesignSystem
import KairoKit

/// Zoom keyframe track supporting body dragging, edge resizing, and double-click creation.
public struct TimelineZoomTrackView: View {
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
        let trackHeight = TimelineTrackStyle.zoom.rowHeight
        let blockHeight = trackHeight - SpacingTokens.sm

        ZStack(alignment: .leading) {
            ColorTokens.primary
                .contentShape(.rect)
                .onTapGesture(count: 2) { location in
                    let pb = space.playbackMs(forX: location.x)
                    model.addZoom(atPlaybackMs: pb)
                }

            ForEach(model.project.timeline.zooms) { zoom in
                if let range = space.playbackRange(sourceStart: zoom.start, sourceEnd: zoom.end) {
                    let xStart = space.x(forPlaybackMs: range.start)
                    let xEnd = space.x(forPlaybackMs: range.end)
                    let width = max(LayoutTokens.Editor.timelineBlockMinWidth, xEnd - xStart)

                    TimelineTrackBlockView(
                        accentColor: TimelineTrackStyle.zoom.accentColor,
                        title: String(format: "%.1f×", zoom.scale),
                        subtitle: zoom.mode.kind.label,
                        width: width,
                        height: blockHeight,
                        isSelected: model.selection == .zoom(zoom.id),
                        isDimmed: zoom.disabled,
                        allowsMove: true,
                        allowsTrimLeft: true,
                        allowsTrimRight: true,
                        onSelect: {
                            model.selection = .zoom(zoom.id)
                        },
                        onMoveChanged: { dx in
                            moveZoom(id: zoom.id, translationX: dx)
                        },
                        onMoveEnded: {
                            dragSnapshot = nil
                        },
                        onTrimLeftChanged: { dx in
                            trimZoom(id: zoom.id, edge: .left, translationX: dx)
                        },
                        onTrimLeftEnded: {
                            dragSnapshot = nil
                        },
                        onTrimRightChanged: { dx in
                            trimZoom(id: zoom.id, edge: .right, translationX: dx)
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
        guard let zoom = model.project.timeline.zooms.first(where: { $0.id == id }) else { return nil }
        let snap = RangeSnapshot(id: id, initialStart: zoom.start, initialEnd: zoom.end)
        dragSnapshot = snap
        return snap
    }

    private func moveZoom(id: UInt64, translationX: CGFloat) {
        guard let snap = ensureSnapshot(for: id) else { return }
        let deltaMs = space.playbackMs(forDeltaX: translationX)
        let moved = TimelineCoordinateSpace.movedRange(
            initialStart: snap.initialStart,
            initialEnd: snap.initialEnd,
            deltaMs: deltaMs,
            bounds: 0...model.sourceDurationMs
        )
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.zooms.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.zooms[idx].start = moved.start
            draft.timeline.zooms[idx].end = moved.end
        }
    }

    private func trimZoom(id: UInt64, edge: TimelineCoordinateSpace.TrimEdge, translationX: CGFloat) {
        guard let snap = ensureSnapshot(for: id) else { return }
        let deltaMs = space.playbackMs(forDeltaX: translationX)
        let trimmed = TimelineCoordinateSpace.trimmedRange(
            initialStart: snap.initialStart,
            initialEnd: snap.initialEnd,
            edge: edge,
            deltaMs: deltaMs,
            bounds: 0...model.sourceDurationMs,
            minLengthMs: KairoZoom.minLengthMs
        )
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.zooms.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.zooms[idx].start = trimmed.start
            draft.timeline.zooms[idx].end = trimmed.end
        }
    }
}
