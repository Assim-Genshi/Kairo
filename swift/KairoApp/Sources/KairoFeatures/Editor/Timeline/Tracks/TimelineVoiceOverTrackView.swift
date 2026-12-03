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
        let initialStart: Double
        let duration: Double
    }

    public init(model: EditorModel, space: TimelineCoordinateSpace) {
        self.model = model
        self.space = space
    }

    public var body: some View {
        let trackHeight = TimelineTrackStyle.voiceOver.rowHeight
        let blockHeight = trackHeight - SpacingTokens.sm

        ZStack(alignment: .leading) {
            ColorTokens.primary

            ForEach(Array(model.project.timeline.voiceovers.enumerated()), id: \.element.id) { index, vo in
                if let range = space.playbackRange(sourceStart: vo.start, sourceEnd: vo.end) {
                    let xStart = space.x(forPlaybackMs: range.start)
                    let xEnd = space.x(forPlaybackMs: range.end)
                    let width = max(LayoutTokens.Editor.timelineBlockMinWidth, xEnd - xStart)

                    TimelineTrackBlockView(
                        accentColor: TimelineTrackStyle.voiceOver.accentColor,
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
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ColorTokens.borderPrimary)
                .frame(height: BorderTokens.hairlineBorder)
        }
    }

    private func moveVoiceOver(id: UInt64, translationX: CGFloat) {
        if dragSnapshot == nil || dragSnapshot?.id != id {
            guard let vo = model.project.timeline.voiceovers.first(where: { $0.id == id }) else { return }
            dragSnapshot = MoveSnapshot(id: id, initialStart: vo.start, duration: vo.duration)
        }
        guard let snap = dragSnapshot else { return }
        let deltaMs = space.playbackMs(forDeltaX: translationX)
        let moved = TimelineCoordinateSpace.movedRange(
            initialStart: snap.initialStart,
            initialEnd: snap.initialStart + snap.duration,
            deltaMs: deltaMs,
            bounds: 0...max(model.sourceDurationMs, snap.initialStart + snap.duration)
        )
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.voiceovers.firstIndex(where: { $0.id == id }) else { return }
            draft.timeline.voiceovers[idx].start = moved.start
        }
    }
}
