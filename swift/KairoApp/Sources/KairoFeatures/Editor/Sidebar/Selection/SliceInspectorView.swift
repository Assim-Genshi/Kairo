import SwiftUI
import KairoDesignSystem
import KairoKit

/// Contextual inspector for a selected timeline clip slice: speed presets, source timing,
/// per-clip audio levels, cursor overrides, and incoming cut cursor transition.
public struct SliceInspectorView: View {
    private let model: EditorModel
    private let sliceID: UInt64

    public init(model: EditorModel, sliceID: UInt64) {
        self.model = model
        self.sliceID = sliceID
    }

    private var sliceIndex: Int? {
        model.project.timeline.slices.firstIndex { $0.id == sliceID }
    }

    private var slice: KairoSlice? {
        sliceIndex.map { model.project.timeline.slices[$0] }
    }

    public var body: some View {
        if let slice, let index = sliceIndex {
            VStack(alignment: .leading, spacing: SpacingTokens.md) {
                KairoInspectorSection("Clip Timing") {
                    HStack {
                        timingChip(label: "In", value: EditorTimecodeFormatter.timecode(ms: slice.start))
                        timingChip(label: "Out", value: EditorTimecodeFormatter.timecode(ms: slice.end))
                        timingChip(label: "Length", value: EditorTimecodeFormatter.compactDuration(ms: slice.playbackLengthMs))
                    }

                    Text("Drag either clip edge in the timeline to trim within the original recording bounds.")
                        .font(TypographyTokens.caption)
                        .foregroundStyle(ColorTokens.contentDimmed)
                }

                KairoInspectorSection("Playback Speed") {
                    let presets: [Double] = [0.5, 1.0, 1.5, 2.0, 3.0, 4.0]
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3), spacing: SpacingTokens.xs) {
                        ForEach(presets, id: \.self) { speed in
                            KairoChoiceChip(
                                String(format: "%.2g×", speed),
                                isSelected: abs(slice.speed - speed) < 0.02
                            ) {
                                mutateSlice(rebuildAudio: true) { $0.speed = speed }
                            }
                        }
                    }

                    KairoSlider(
                        "Custom Speed",
                        value: Binding(
                            get: { slice.speed },
                            set: { v in mutateSlice(coalesce: true, rebuildAudio: false) { $0.speed = v } }
                        ),
                        in: 0.25...8.0,
                        defaultValue: 1.0,
                        format: { String(format: "%.2f×", $0) },
                        onEditingChanged: { editing in
                            if !editing { model.flushAudioRebuild() }
                        }
                    )
                }

                KairoInspectorSection("Clip Audio") {
                    KairoSlider(
                        "Mic Volume",
                        value: Binding(
                            get: { slice.micVolume },
                            set: { v in mutateSlice(coalesce: true, rebuildAudio: false) { $0.micVolume = v } }
                        ),
                        in: 0...2.0,
                        defaultValue: 1.0,
                        format: { "\(Int(($0 * 100).rounded()))%" },
                        onEditingChanged: { editing in
                            if !editing { model.flushAudioRebuild() }
                        }
                    )

                    KairoSlider(
                        "System Audio",
                        value: Binding(
                            get: { slice.systemVolume },
                            set: { v in mutateSlice(coalesce: true, rebuildAudio: false) { $0.systemVolume = v } }
                        ),
                        in: 0...2.0,
                        defaultValue: 1.0,
                        format: { "\(Int(($0 * 100).rounded()))%" },
                        onEditingChanged: { editing in
                            if !editing { model.flushAudioRebuild() }
                        }
                    )
                }

                KairoInspectorSection("Clip Cursor") {
                    KairoToggleRow(
                        "Hide Cursor in Clip",
                        isOn: Binding(
                            get: { slice.hideCursor },
                            set: { v in mutateSlice(rebuildAudio: false) { $0.hideCursor = v } }
                        )
                    )

                    KairoToggleRow(
                        "Raw Unsmoothed Cursor",
                        isOn: Binding(
                            get: { slice.noSmoothing },
                            set: { v in mutateSlice(rebuildAudio: false) { $0.noSmoothing = v } }
                        )
                    )

                    if index > 0 {
                        KairoButton(
                            slice.cursorTransition.isGlide
                                ? "Incoming Cut: Glide (\(Int(slice.cursorTransition.durationMs)) ms)"
                                : "Incoming Cut: Instant Snap",
                            icon: .arrowLeftRight,
                            variant: .secondary,
                            size: .compact
                        ) {
                            model.selection = .cutSeam(incomingSliceID: slice.id)
                        }
                    }
                }
            }
        }
    }

    private func timingChip(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
            Text(label)
                .font(TypographyTokens.caption)
                .foregroundStyle(ColorTokens.contentDimmed)
            Text(value)
                .font(TypographyTokens.monoSmall)
                .foregroundStyle(ColorTokens.contentPrimary)
        }
        .padding(SpacingTokens.xs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.secondary)
        .clipShape(.rect(cornerRadius: RadiusTokens.xs, style: .continuous))
    }

    private func mutateSlice(coalesce: Bool = false, rebuildAudio: Bool, _ transform: (inout KairoSlice) -> Void) {
        model.mutateProject(coalesce: coalesce, rebuildAudio: rebuildAudio) { draft in
            guard let idx = draft.timeline.slices.firstIndex(where: { $0.id == sliceID }) else { return }
            transform(&draft.timeline.slices[idx])
        }
    }
}
