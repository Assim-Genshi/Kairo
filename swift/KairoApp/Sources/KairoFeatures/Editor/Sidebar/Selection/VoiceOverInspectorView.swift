import SwiftUI
import KairoDesignSystem
import KairoKit

/// Contextual inspector for a selected voice-over narration clip.
public struct VoiceOverInspectorView: View {
    private let model: EditorModel
    private let voiceOverID: UInt64

    public init(model: EditorModel, voiceOverID: UInt64) {
        self.model = model
        self.voiceOverID = voiceOverID
    }

    private var voiceOver: KairoVoiceOver? {
        model.project.timeline.voiceovers.first { $0.id == voiceOverID }
    }

    public var body: some View {
        if let voiceOver {
            VStack(alignment: .leading, spacing: SpacingTokens.md) {
                KairoInspectorSection("Voice-Over Clip") {
                    Text(URL(fileURLWithPath: voiceOver.file).lastPathComponent)
                        .font(TypographyTokens.caption)
                        .foregroundStyle(ColorTokens.contentSecondary)
                        .lineLimit(1)

                    HStack {
                        Text("Starts \(EditorTimecodeFormatter.timecode(ms: voiceOver.start))")
                            .font(TypographyTokens.monoSmall)
                            .foregroundStyle(ColorTokens.contentPrimary)
                        Spacer()
                        Text(EditorTimecodeFormatter.compactDuration(ms: voiceOver.duration))
                            .font(TypographyTokens.monoSmall)
                            .foregroundStyle(ColorTokens.contentSecondary)
                    }

                    KairoSlider(
                        "Narration Volume",
                        value: Binding(
                            get: { voiceOver.volume },
                            set: { v in
                                model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
                                    guard let idx = draft.timeline.voiceovers.firstIndex(where: { $0.id == voiceOverID }) else { return }
                                    draft.timeline.voiceovers[idx].volume = v
                                }
                            }
                        ),
                        in: 0...2.0,
                        defaultValue: 1.0,
                        format: { "\(Int(($0 * 100).rounded()))%" },
                        onEditingChanged: { editing in
                            if !editing { model.flushAudioRebuild() }
                        }
                    )
                }
            }
        }
    }
}
