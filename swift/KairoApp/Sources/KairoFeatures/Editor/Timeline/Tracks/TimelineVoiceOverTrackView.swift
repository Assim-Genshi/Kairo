import AppKit
import SwiftUI
import KairoDesignSystem
import KairoKit

/// Voice-over narration track supporting selection, magnetic snapping, and horizontal repositioning.
public struct TimelineVoiceOverTrackView: View {
    private let model: EditorModel
    private let space: TimelineCoordinateSpace
    private let onSnapGuideChanged: (CGFloat?) -> Void

    @State private var dragSnapshot: MoveSnapshot?

    private struct MoveSnapshot {
        let id: UInt64
        let initialPlaybackStart: Double
        let durationMs: Double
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
        let trackHeight = TimelineTrackStyle.voiceOver.rowHeight
        let blockHeight = trackHeight - SpacingTokens.sm

        ZStack(alignment: .leading) {
            Color.clear

            TimelineTrackLaneBackgroundView(
                width: space.playbackWidth,
                height: blockHeight
            )

            ForEach(Array(model.project.timeline.voiceovers.enumerated()), id: \.element.id) { index, vo in
                if let range = space.voiceOverPlaybackRange(sourceStart: vo.start, durationMs: vo.duration) {
                    let xStart = space.x(forPlaybackMs: range.start)
                    let xEnd = space.x(forPlaybackMs: range.end)
                    let width = max(LayoutTokens.Editor.timelineBlockMinWidth, xEnd - xStart)

                    TimelineTrackBlockView(
                        accentColor: TimelineTrackStyle.voiceOver.accentColor,
                        selectedBorderColor: TimelineTrackStyle.voiceOver.selectedBorderColor,
                        title: "Voice \(index + 1)",
                        subtitle: EditorTimecodeFormatter.compactDuration(ms: vo.duration),
                        width: width,
                        height: blockHeight,
                        isSelected: model.selection == .voiceOver(vo.id),
                        allowsMove: true,
                        allowsTrimLeft: false,
                        allowsTrimRight: false,
                        onSelect: {
                            model.selection = .voiceOver(vo.id)
                        },
                        onMoveBegan: {
                            beginDrag(for: vo.id)
                        },
                        onMoveChanged: { dx in
                            moveVoiceOver(id: vo.id, translationX: dx)
                        },
                        onMoveEnded: {
                            dragSnapshot = nil
                            onSnapGuideChanged(nil)
                            model.flushAudioRebuild()
                        }
                    )
                    .offset(x: xStart)
                }
            }
        }
        .frame(width: space.contentWidth, height: trackHeight)
    }

    private func beginDrag(for id: UInt64) {
        guard let vo = model.project.timeline.voiceovers.first(where: { $0.id == id }) else {
            dragSnapshot = nil
            return
        }

        var snapTargets: [Double] = [0.0, space.durationMs, model.playheadMs]
        snapTargets.append(contentsOf: space.links.dropFirst().map(\.pbStart))
        for other in model.project.timeline.voiceovers where other.id != id {
            if let otherPb = space.voiceOverPlaybackRange(sourceStart: other.start, durationMs: other.duration) {
                snapTargets.append(otherPb.start)
                snapTargets.append(otherPb.end)
            }
        }

        dragSnapshot = MoveSnapshot(
            id: id,
            initialPlaybackStart: space.playbackMs(forSourceMs: vo.start),
            durationMs: vo.duration,
            snapTargetsPb: snapTargets
        )
    }

    private func moveVoiceOver(id: UInt64, translationX: CGFloat) {
        if dragSnapshot == nil || dragSnapshot?.id != id {
            beginDrag(for: id)
        }
        guard let snap = dragSnapshot else { return }
        let deltaPbMs = space.playbackMs(forDeltaX: translationX)
        let snapEnabled = !NSEvent.modifierFlags.contains(.option)
        let moved = space.movedVoiceOverSourceStart(
            initialPlaybackStart: snap.initialPlaybackStart,
            durationMs: snap.durationMs,
            deltaPlaybackMs: deltaPbMs,
            snapTargetsPb: snap.snapTargetsPb,
            snapEnabled: snapEnabled
        )
        onSnapGuideChanged(moved.snappedPlaybackMs.map(space.x(forPlaybackMs:)))
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.voiceovers.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.voiceovers[idx].start = moved.sourceStart
        }
    }
}
