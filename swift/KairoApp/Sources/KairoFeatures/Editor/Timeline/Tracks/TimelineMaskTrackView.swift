import AppKit
import SwiftUI
import KairoDesignSystem
import KairoKit

/// Privacy mask / highlight track supporting automatic multi-lane stacking when masks overlap,
/// inline exposure warning indicators on affected mask blocks, magnetic snapping, and
/// hover-ghost click placement on any empty lane slot.
public struct TimelineMaskTrackView: View {
    private let model: EditorModel
    private let space: TimelineCoordinateSpace
    private let onSnapGuideChanged: (CGFloat?) -> Void

    @State private var dragSnapshot: RangeSnapshot?
    @State private var hoverPoint: CGPoint?

    private struct RangeSnapshot {
        let id: UInt64
        let initialSourceStart: Double
        let initialSourceEnd: Double
        let initialPlaybackStart: Double
        let initialPlaybackEnd: Double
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
        let laneCount = max(1, (placed.map(\.lane).max() ?? 0) + 1)
        let totalHeight = CGFloat(laneCount) * laneHeight
        let ghostPlacement = resolvedGhost(
            at: hoverPoint,
            placed: placed,
            laneHeight: laneHeight,
            laneCount: laneCount
        )

        ZStack(alignment: .topLeading) {
            Color.clear
                .contentShape(.rect)
                .kairoCursor(ghostPlacement != nil ? .pointingHand : .arrow)
                .onTapGesture { location in
                    if let placement = resolvedGhost(
                        at: location,
                        placed: placed,
                        laneHeight: laneHeight,
                        laneCount: laneCount
                    ) {
                        model.addMask(sourceStart: placement.sourceStart, sourceEnd: placement.sourceEnd)
                    }
                }

            ForEach(0..<laneCount, id: \.self) { lane in
                TimelineTrackLaneBackgroundView(
                    width: space.playbackWidth,
                    height: blockHeight
                )
                .offset(y: CGFloat(lane) * laneHeight + SpacingTokens.xs)
            }

            if let ghostPlacement {
                let ghostY = CGFloat(ghostPlacement.lane) * laneHeight + SpacingTokens.xs
                TimelineGhostBlockView(
                    accentColor: TimelineTrackStyle.mask.accentColor,
                    title: KairoMaskKind.blur.label,
                    width: ghostPlacement.width,
                    height: blockHeight
                )
                .offset(x: ghostPlacement.xStart, y: ghostY)
            }

            ForEach(placed, id: \.mask.id) { item in
                let mask = item.mask
                if let range = space.playbackRange(sourceStart: mask.start, sourceEnd: mask.end) {
                    let xStart = space.x(forPlaybackMs: range.start)
                    let xEnd = space.x(forPlaybackMs: range.end)
                    let width = max(LayoutTokens.Editor.timelineBlockMinWidth, xEnd - xStart)
                    let yOffset = CGFloat(item.lane) * laneHeight + SpacingTokens.xs
                    let maskLength = max(1.0, range.end - range.start)
                    let warningSpans: [TimelineTrackBlockView.WarningSpan] = model
                        .activeExposures(forMaskID: mask.id)
                        .compactMap { exp in
                            let lo = max(range.start, exp.startPlaybackMs)
                            let hi = min(range.end, exp.endPlaybackMs)
                            guard hi - lo >= 1.0 else { return nil }
                            return TimelineTrackBlockView.WarningSpan(
                                startFraction: CGFloat((lo - range.start) / maskLength),
                                endFraction: CGFloat((hi - range.start) / maskLength)
                            )
                        }

                    TimelineTrackBlockView(
                        accentColor: TimelineTrackStyle.mask.accentColor,
                        selectedBorderColor: TimelineTrackStyle.mask.selectedBorderColor,
                        title: mask.kind.label,
                        subtitle: EditorTimecodeFormatter.compactDuration(ms: mask.end - mask.start),
                        width: width,
                        height: blockHeight,
                        isSelected: model.selection == .mask(mask.id),
                        allowsMove: true,
                        allowsTrimLeft: true,
                        allowsTrimRight: true,
                        warningSpans: warningSpans,
                        onSelect: {
                            model.selection = .mask(mask.id)
                        },
                        onMoveBegan: {
                            beginDrag(for: mask.id)
                        },
                        onMoveChanged: { dx in
                            moveMask(id: mask.id, translationX: dx)
                        },
                        onMoveEnded: {
                            finishDrag()
                        },
                        onTrimLeftBegan: {
                            beginDrag(for: mask.id)
                        },
                        onTrimLeftChanged: { dx in
                            trimMask(id: mask.id, edge: .left, translationX: dx)
                        },
                        onTrimLeftEnded: {
                            finishDrag()
                        },
                        onTrimRightBegan: {
                            beginDrag(for: mask.id)
                        },
                        onTrimRightChanged: { dx in
                            trimMask(id: mask.id, edge: .right, translationX: dx)
                        },
                        onTrimRightEnded: {
                            finishDrag()
                        }
                    )
                    .offset(x: xStart, y: yOffset)
                }
            }
        }
        .frame(width: space.contentWidth, height: totalHeight)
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
        placed: [(mask: KairoMask, lane: Int)],
        laneHeight: CGFloat,
        laneCount: Int
    ) -> TimelineGhostPlacement? {
        guard dragSnapshot == nil, let point, laneHeight > 0 else { return nil }
        let lane = min(max(0, Int(point.y / laneHeight)), laneCount - 1)
        let laneRanges = placed
            .filter { $0.lane == lane }
            .map { ($0.mask.start, $0.mask.end) }

        return TimelineGhostPlacement.resolve(
            hoverX: point.x,
            space: space,
            sourceDurationMs: model.sourceDurationMs,
            occupiedSourceRanges: laneRanges,
            defaultDurationMs: TimelineGhostPlacement.defaultMaskDurationMs,
            minLengthMs: KairoMask.minLengthMs,
            lane: lane
        )
    }

    private func beginDrag(for id: UInt64) {
        guard let mask = model.project.timeline.masks.first(where: { $0.id == id }),
              let pb = space.playbackRange(sourceStart: mask.start, sourceEnd: mask.end)
        else {
            dragSnapshot = nil
            return
        }

        var snapTargets: [Double] = [0.0, space.durationMs, model.playheadMs]
        snapTargets.append(contentsOf: space.links.dropFirst().map(\.pbStart))
        for other in model.project.timeline.masks where other.id != id {
            if let otherPb = space.playbackRange(sourceStart: other.start, sourceEnd: other.end) {
                snapTargets.append(otherPb.start)
                snapTargets.append(otherPb.end)
            }
        }

        dragSnapshot = RangeSnapshot(
            id: id,
            initialSourceStart: mask.start,
            initialSourceEnd: mask.end,
            initialPlaybackStart: pb.start,
            initialPlaybackEnd: pb.end,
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

    private func moveMask(id: UInt64, translationX: CGFloat) {
        guard let snap = currentSnapshot(for: id) else { return }
        let deltaPbMs = space.playbackMs(forDeltaX: translationX)
        let snapEnabled = !NSEvent.modifierFlags.contains(.option)
        let moved = space.movedSourceRange(
            initialPlaybackStart: snap.initialPlaybackStart,
            initialPlaybackEnd: snap.initialPlaybackEnd,
            deltaPlaybackMs: deltaPbMs,
            snapTargetsPb: snap.snapTargetsPb,
            snapEnabled: snapEnabled
        )
        onSnapGuideChanged(moved.snappedPlaybackMs.map(space.x(forPlaybackMs:)))
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.masks.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.masks[idx].start = moved.start
            draft.timeline.masks[idx].end = moved.end
        }
    }

    private func trimMask(id: UInt64, edge: TimelineCoordinateSpace.TrimEdge, translationX: CGFloat) {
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
            minSourceLengthMs: KairoMask.minLengthMs,
            minPlaybackLengthMs: KairoMask.minLengthMs,
            snapTargetsPb: snap.snapTargetsPb,
            snapEnabled: snapEnabled
        )
        onSnapGuideChanged(trimmed.snappedPlaybackMs.map(space.x(forPlaybackMs:)))
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.masks.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.masks[idx].start = trimmed.start
            draft.timeline.masks[idx].end = trimmed.end
        }
    }

    private func finishDrag() {
        dragSnapshot = nil
        onSnapGuideChanged(nil)
    }
}
