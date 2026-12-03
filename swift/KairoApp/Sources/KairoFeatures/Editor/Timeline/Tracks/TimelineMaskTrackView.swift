import SwiftUI
import KairoDesignSystem
import KairoKit

/// Privacy mask / highlight track supporting automatic multi-lane stacking when masks overlap.
public struct TimelineMaskTrackView: View {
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

    public static func computeLanes(for masks: [KairoMask]) -> [(mask: KairoMask, lane: Int)] {
        let sorted = masks.sorted { $0.start < $1.start }
        var laneEnds: [Double] = []
        var placed: [(KairoMask, Int)] = []

        for mask in sorted {
            if let freeLane = laneEnds.firstIndex(where: { $0 <= mask.start + 1.0 }) {
                laneEnds[freeLane] = mask.end
                placed.append((mask, freeLane))
            } else {
                laneEnds.append(mask.end)
                placed.append((mask, laneEnds.count - 1))
            }
        }
        return placed
    }

    public static func totalHeight(for masks: [KairoMask]) -> CGFloat {
        let laneCount = max(1, (computeLanes(for: masks).map(\.lane).max() ?? 0) + 1)
        return CGFloat(laneCount) * TimelineTrackStyle.mask.rowHeight
    }

    public var body: some View {
        let laneHeight = TimelineTrackStyle.mask.rowHeight
        let blockHeight = laneHeight - SpacingTokens.sm
        let placed = Self.computeLanes(for: model.project.timeline.masks)
        let totalHeight = Self.totalHeight(for: model.project.timeline.masks)

        ZStack(alignment: .topLeading) {
            ColorTokens.primary

            ForEach(placed, id: \.mask.id) { item in
                let mask = item.mask
                if let range = space.playbackRange(sourceStart: mask.start, sourceEnd: mask.end) {
                    let xStart = space.x(forPlaybackMs: range.start)
                    let xEnd = space.x(forPlaybackMs: range.end)
                    let width = max(LayoutTokens.Editor.timelineBlockMinWidth, xEnd - xStart)
                    let yOffset = CGFloat(item.lane) * laneHeight + SpacingTokens.xs

                    TimelineTrackBlockView(
                        accentColor: TimelineTrackStyle.mask.accentColor,
                        title: mask.kind.label,
                        subtitle: EditorTimecodeFormatter.compactDuration(ms: mask.end - mask.start),
                        width: width,
                        height: blockHeight,
                        isSelected: model.selection == .mask(mask.id),
                        allowsMove: true,
                        allowsTrimLeft: true,
                        allowsTrimRight: true,
                        onSelect: {
                            model.selection = .mask(mask.id)
                        },
                        onMoveChanged: { dx in
                            moveMask(id: mask.id, translationX: dx)
                        },
                        onMoveEnded: {
                            dragSnapshot = nil
                        },
                        onTrimLeftChanged: { dx in
                            trimMask(id: mask.id, edge: .left, translationX: dx)
                        },
                        onTrimLeftEnded: {
                            dragSnapshot = nil
                        },
                        onTrimRightChanged: { dx in
                            trimMask(id: mask.id, edge: .right, translationX: dx)
                        },
                        onTrimRightEnded: {
                            dragSnapshot = nil
                        }
                    )
                    .offset(x: xStart, y: yOffset)
                }
            }
        }
        .frame(width: space.contentWidth, height: totalHeight)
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
        guard let mask = model.project.timeline.masks.first(where: { $0.id == id }) else { return nil }
        let snap = RangeSnapshot(id: id, initialStart: mask.start, initialEnd: mask.end)
        dragSnapshot = snap
        return snap
    }

    private func moveMask(id: UInt64, translationX: CGFloat) {
        guard let snap = ensureSnapshot(for: id) else { return }
        let deltaMs = space.playbackMs(forDeltaX: translationX)
        let moved = TimelineCoordinateSpace.movedRange(
            initialStart: snap.initialStart,
            initialEnd: snap.initialEnd,
            deltaMs: deltaMs,
            bounds: 0...model.sourceDurationMs
        )
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.masks.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.masks[idx].start = moved.start
            draft.timeline.masks[idx].end = moved.end
        }
    }

    private func trimMask(id: UInt64, edge: TimelineCoordinateSpace.TrimEdge, translationX: CGFloat) {
        guard let snap = ensureSnapshot(for: id) else { return }
        let deltaMs = space.playbackMs(forDeltaX: translationX)
        let trimmed = TimelineCoordinateSpace.trimmedRange(
            initialStart: snap.initialStart,
            initialEnd: snap.initialEnd,
            edge: edge,
            deltaMs: deltaMs,
            bounds: 0...model.sourceDurationMs,
            minLengthMs: KairoMask.minLengthMs
        )
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.masks.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.masks[idx].start = trimmed.start
            draft.timeline.masks[idx].end = trimmed.end
        }
    }
}
