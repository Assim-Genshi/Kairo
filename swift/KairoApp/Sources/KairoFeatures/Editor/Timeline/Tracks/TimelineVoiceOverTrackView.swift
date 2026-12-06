import SwiftUI
import KairoDesignSystem
import KairoKit

/// Voice-over narration track supporting selection and horizontal repositioning along the timeline.
public struct TimelineVoiceOverTrackView: View {
    private let model: EditorModel
    private let space: TimelineCoordinateSpace

    @State private var dragSnapshot: MoveSnapshot?

    private struct MoveSnapshot {
        let id: UInt64
        let initialPlaybackStart: Double
        let durationMs: Double
    }

    public init(model: EditorModel, space: TimelineCoordinateSpace) {
        self.model = model
        self.space = space
    }

    public var body: some View {
        let trackHeight = TimelineTrackStyle.voiceOver.rowHeight
        let blockHeight = trackHeight - SpacingTokens.sm

        ZStack(alignment: .leading) {
            Color.clear

            TimelineTrackLaneBackgroundView(
                trackAccent: TimelineTrackStyle.voiceOver.accentColor,
                width: space.contentWidth,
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
        dragSnapshot = MoveSnapshot(
            id: id,
            initialPlaybackStart: space.playbackMs(forSourceMs: vo.start),
            durationMs: vo.duration
        )
    }

    private func moveVoiceOver(id: UInt64, translationX: CGFloat) {
        if dragSnapshot == nil || dragSnapshot?.id != id {
            beginDrag(for: id)
        }
        guard let snap = dragSnapshot else { return }
        let deltaPbMs = space.playbackMs(forDeltaX: translationX)
        let nextSrcStart = space.movedVoiceOverSourceStart(
            initialPlaybackStart: snap.initialPlaybackStart,
            durationMs: snap.durationMs,
            deltaPlaybackMs: deltaPbMs
        )
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.voiceovers.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.voiceovers[idx].start = nextSrcStart
        }
    }
}
