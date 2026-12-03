import SwiftUI
import KairoDesignSystem
import KairoKit

/// Contextual inspector for a cut seam between two clips: controls the cursor-only smooth glide
/// transition across the cut while keeping the screen video cut clean.
public struct CutSeamInspectorView: View {
    private let model: EditorModel
    private let incomingSliceID: UInt64

    public init(model: EditorModel, incomingSliceID: UInt64) {
        self.model = model
        self.incomingSliceID = incomingSliceID
    }

    private var slice: KairoSlice? {
        model.project.timeline.slices.first { $0.id == incomingSliceID }
    }

    public var body: some View {
        if let slice {
            let isGlide = slice.cursorTransition.isGlide
            let durationMs = isGlide ? slice.cursorTransition.durationMs : 350.0

            VStack(alignment: .leading, spacing: SpacingTokens.md) {
                KairoInspectorSection("Cursor-Only Cut Transition") {
                    Text("The screen video cuts cleanly across the seam while only the cursor glides from the outgoing position into the incoming clip.")
                        .font(TypographyTokens.caption)
                        .foregroundStyle(ColorTokens.contentSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: SpacingTokens.xs) {
                        KairoChoiceChip("Smooth Glide", icon: .arrowLeftRight, isSelected: isGlide) {
                            setTransition(.glide(durationMs: max(100, durationMs)))
                        }
                        KairoChoiceChip("Instant Snap", isSelected: !isGlide) {
                            setTransition(.none)
                        }
                    }

                    if isGlide {
                        KairoSlider(
                            "Glide Duration",
                            value: Binding(
                                get: { durationMs },
                                set: { next in setTransition(.glide(durationMs: next), coalesce: true) }
                            ),
                            in: 100...800,
                            step: 10,
                            defaultValue: 350,
                            format: { "\(Int($0.rounded())) ms" }
                        )
                    }
                }

                KairoInspectorSection("Preview Cut") {
                    KairoButton("Jump Before Cut & Play", icon: .play, variant: .secondary, size: .compact) {
                        let space = TimelineCoordinateSpace(
                            durationMs: model.durationMs,
                            contentWidth: 1000,
                            links: model.timeMapLinks
                        )
                        let seamPb = space.playbackMs(forSourceMs: slice.start)
                        model.seek(toPlaybackMs: max(0, seamPb - 500))
                        model.play()
                    }
                }
            }
        }
    }

    private func setTransition(_ transition: KairoCursorTransition, coalesce: Bool = false) {
        model.mutateProject(coalesce: coalesce, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.slices.firstIndex(where: { $0.id == incomingSliceID }) else { return }
            draft.timeline.slices[idx].cursorTransition = transition
        }
    }
}
