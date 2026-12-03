import SwiftUI
import KairoDesignSystem
import KairoKit

/// Captions & Transcript inspector: visibility/size, Apple Speech or local Whisper transcription
/// with progress tracking, and inline-editable caption lines.
public struct CaptionsSidebarView: View {
    private let model: EditorModel

    @State private var selectedEngine: TranscriptionEngineDto = .appleSpeech
    @State private var editingLineIndex: UInt32?
    @State private var editingDraft: String = ""

    public init(model: EditorModel) {
        self.model = model
    }

    private var captions: KairoCaptionStyle { model.project.style.captions }

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            KairoInspectorSection("Captions Style") {
                KairoToggleRow(
                    "Show Captions",
                    isOn: Binding(
                        get: { captions.show },
                        set: { v in model.mutateProject(rebuildAudio: false) { $0.style.captions.show = v } }
                    )
                )

                KairoSlider(
                    "Text Size",
                    value: Binding(
                        get: { captions.size },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.captions.size = v } }
                    ),
                    in: 0.6...2.0,
                    defaultValue: 1.0,
                    format: { String(format: "%.2f×", $0) }
                )
            }

            KairoInspectorSection("Transcribe Speech") {
                Picker("Engine", selection: $selectedEngine) {
                    Text("Apple Speech (Built-in)").tag(TranscriptionEngineDto.appleSpeech)
                    ForEach(model.whisperModels, id: \.name) { whisper in
                        Text(
                            whisper.isDownloaded
                                ? "Whisper \(whisper.name) (Ready)"
                                : "Whisper \(whisper.name) (\(whisper.sizeMb) MB)"
                        )
                        .tag(whisper.engine)
                    }
                }
                .labelsHidden()

                if model.isTranscribing {
                    VStack(alignment: .leading, spacing: SpacingTokens.xs) {
                        ProgressView(value: Double(model.transcribePermille) / 1000.0)
                            .tint(ColorTokens.accentPrimary)
                        Text(
                            model.transcribePhase == 1
                                ? "Downloading model (\(model.transcribePermille / 10)%)…"
                                : "Transcribing (\(model.transcribePermille / 10)%)…"
                        )
                        .font(TypographyTokens.caption)
                        .foregroundStyle(ColorTokens.contentSecondary)
                    }
                } else {
                    KairoButton(
                        model.captionLines.isEmpty ? "Generate Captions" : "Re-Transcribe",
                        icon: .closedCaption,
                        variant: .primary,
                        size: .compact
                    ) {
                        model.startTranscription(engine: selectedEngine)
                    }
                }
            }

            if !model.captionLines.isEmpty {
                KairoInspectorSection("Transcript (\(model.captionLines.count))") {
                    VStack(alignment: .leading, spacing: SpacingTokens.xs) {
                        ForEach(model.captionLines, id: \.index) { line in
                            captionLineRow(line)
                        }
                    }
                }
            }
        }
    }

    private func captionLineRow(_ line: CaptionLineDto) -> some View {
        VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
            HStack {
                Button {
                    let space = TimelineCoordinateSpace(
                        durationMs: model.durationMs,
                        contentWidth: 1000,
                        links: model.timeMapLinks
                    )
                    model.seek(toPlaybackMs: space.playbackMs(forSourceMs: line.startMs))
                } label: {
                    Text(EditorTimecodeFormatter.timecode(ms: line.startMs))
                        .font(TypographyTokens.monoSmall)
                        .foregroundStyle(ColorTokens.accentPrimary)
                }
                .buttonStyle(.plain)
                .kairoCursor(.pointingHand)

                Spacer()

                if editingLineIndex != line.index {
                    Button("Edit") {
                        editingLineIndex = line.index
                        editingDraft = line.text
                    }
                    .buttonStyle(.plain)
                    .font(TypographyTokens.caption)
                    .foregroundStyle(ColorTokens.contentDimmed)
                }
            }

            if editingLineIndex == line.index {
                TextField("Caption text", text: $editingDraft)
                    .textFieldStyle(.roundedBorder)
                    .font(TypographyTokens.inspectorLabel)
                    .onSubmit {
                        model.editCaptionLine(index: line.index, newText: editingDraft)
                        editingLineIndex = nil
                    }
                    .onExitCommand {
                        editingLineIndex = nil
                    }
            } else {
                Text(line.text)
                    .font(TypographyTokens.inspectorLabel)
                    .foregroundStyle(ColorTokens.contentPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(SpacingTokens.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.secondary)
        .clipShape(.rect(cornerRadius: RadiusTokens.xs, style: .continuous))
    }
}
