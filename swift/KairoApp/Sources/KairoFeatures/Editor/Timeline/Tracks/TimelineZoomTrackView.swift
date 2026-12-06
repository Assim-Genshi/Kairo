import SwiftUI
import KairoDesignSystem
import KairoKit

/// Zoom keyframe track supporting body dragging, edge resizing, and hover-ghost click placement.
public struct TimelineZoomTrackView: View {
    private let model: EditorModel
    private let space: TimelineCoordinateSpace

    @State private var dragSnapshot: RangeSnapshot?
    @State private var hoverPoint: CGPoint?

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
        let trackHeight = TimelineTrackStyle.zoom.rowHeight
        let blockHeight = trackHeight - SpacingTokens.sm
        let occupiedRanges = model.project.timeline.zooms.map { ($0.start, $0.end) }
        let ghostPlacement = resolvedGhost(at: hoverPoint, occupiedRanges: occupiedRanges)

        ZStack(alignment: .leading) {
            Color.clear
                .contentShape(.rect)
                .kairoCursor(ghostPlacement != nil ? .pointingHand : .arrow)
                .onTapGesture { location in
                    if let placement = resolvedGhost(at: location, occupiedRanges: occupiedRanges) {
                        model.addZoom(sourceStart: placement.sourceStart, sourceEnd: placement.sourceEnd)
                    }
                }

            TimelineTrackLaneBackgroundView(
                trackAccent: TimelineTrackStyle.zoom.accentColor,
                width: space.contentWidth,
                height: blockHeight
            )

            if let ghostPlacement {
                TimelineGhostBlockView(
                    accentColor: TimelineTrackStyle.zoom.accentColor,
                    title: String(format: "%.1f×", model.project.style.defaultZoom),
                    width: ghostPlacement.width,
                    height: blockHeight
                )
                .offset(x: ghostPlacement.xStart)
            }

            ForEach(model.project.timeline.zooms) { zoom in
                if let range = space.playbackRange(sourceStart: zoom.start, sourceEnd: zoom.end) {
                    let xStart = space.x(forPlaybackMs: range.start)
                    let xEnd = space.x(forPlaybackMs: range.end)
                    let width = max(LayoutTokens.Editor.timelineBlockMinWidth, xEnd - xStart)

                    TimelineTrackBlockView(
                        accentColor: TimelineTrackStyle.zoom.accentColor,
                        selectedBorderColor: TimelineTrackStyle.zoom.selectedBorderColor,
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
                        onMoveBegan: {
                            beginDrag(for: zoom.id)
                        },
                        onMoveChanged: { dx in
                            moveZoom(id: zoom.id, translationX: dx)
                        },
                        onMoveEnded: {
                            dragSnapshot = nil
                        },
                        onTrimLeftBegan: {
                            beginDrag(for: zoom.id)
                        },
                        onTrimLeftChanged: { dx in
                            trimZoom(id: zoom.id, edge: .left, translationX: dx)
                        },
                        onTrimLeftEnded: {
                            dragSnapshot = nil
                        },
                        onTrimRightBegan: {
                            beginDrag(for: zoom.id)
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
        .onContinuousHover(coordinateSpace: .local) { phase in
            switch phase {
            case .active(let location):
                hoverPoint = location
            case .ended:
                hoverPoint = nil
            }
        }
    }

    private func resolvedGhost(
        at point: CGPoint?,
        occupiedRanges: [(start: Double, end: Double)]
    ) -> TimelineGhostPlacement? {
        guard dragSnapshot == nil, let point else { return nil }
        return TimelineGhostPlacement.resolve(
            hoverX: point.x,
            space: space,
            sourceDurationMs: model.sourceDurationMs,
            occupiedSourceRanges: occupiedRanges,
            defaultDurationMs: TimelineGhostPlacement.defaultZoomDurationMs,
            minLengthMs: KairoZoom.minLengthMs
        )
    }

    private func beginDrag(for id: UInt64) {
        guard let zoom = model.project.timeline.zooms.first(where: { $0.id == id }),
              let pb = space.playbackRange(sourceStart: zoom.start, sourceEnd: zoom.end)
        else {
            dragSnapshot = nil
            return
        }
        dragSnapshot = RangeSnapshot(
            id: id,
            initialSourceStart: zoom.start,
            initialSourceEnd: zoom.end,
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

    private func moveZoom(id: UInt64, translationX: CGFloat) {
        guard let snap = currentSnapshot(for: id) else { return }
        let deltaPbMs = space.playbackMs(forDeltaX: translationX)
        let moved = space.movedSourceRange(
            initialPlaybackStart: snap.initialPlaybackStart,
            initialPlaybackEnd: snap.initialPlaybackEnd,
            deltaPlaybackMs: deltaPbMs
        )
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.zooms.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.zooms[idx].start = moved.start
            draft.timeline.zooms[idx].end = moved.end
        }
    }

    private func trimZoom(id: UInt64, edge: TimelineCoordinateSpace.TrimEdge, translationX: CGFloat) {
        guard let snap = currentSnapshot(for: id) else { return }
        let deltaPbMs = space.playbackMs(forDeltaX: translationX)
        let trimmed = space.trimmedSourceRange(
            initialSourceStart: snap.initialSourceStart,
            initialSourceEnd: snap.initialSourceEnd,
            initialPlaybackStart: snap.initialPlaybackStart,
            initialPlaybackEnd: snap.initialPlaybackEnd,
            edge: edge,
            deltaPlaybackMs: deltaPbMs,
            minSourceLengthMs: KairoZoom.minLengthMs
        )
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.zooms.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.zooms[idx].start = trimmed.start
            draft.timeline.zooms[idx].end = trimmed.end
        }
    }
}
