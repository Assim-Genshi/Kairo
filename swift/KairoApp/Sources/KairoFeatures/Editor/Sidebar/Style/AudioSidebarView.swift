import AppKit
import SwiftUI
import UniformTypeIdentifiers
import KairoDesignSystem
import KairoKit

/// Audio & Voice-Over inspector: master volume, mic/system mutes with silence detection,
/// voice enhancement, background music import/volume, and live voice-over recording + ducking.
public struct AudioSidebarView: View {
    private let model: EditorModel

    public init(model: EditorModel) {
        self.model = model
    }

    private var audio: KairoAudioStyle { model.project.style.audio }

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            KairoInspectorSection("Recorded Audio") {
                KairoSlider(
                    "Master Volume",
                    value: Binding(
                        get: { audio.volume },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.audio.volume = v } }
                    ),
                    in: 0...2.0,
                    defaultValue: 1.0,
                    format: { "\(Int(($0 * 100).rounded()))%" },
                    onEditingChanged: { editing in
                        if !editing { model.flushAudioRebuild() }
                    }
                )

                KairoToggleRow(
                    "Mute Microphone",
                    subtitle: model.trackPeaks.ready && model.trackPeaks.micSilent ? "Microphone track appears silent" : nil,
                    isOn: Binding(
                        get: { audio.muteMic },
                        set: { v in model.mutateProject(rebuildAudio: true) { $0.style.audio.muteMic = v } }
                    )
                )

                KairoToggleRow(
                    "Mute System Audio",
                    subtitle: model.trackPeaks.ready && model.trackPeaks.systemSilent ? "System audio track appears silent" : nil,
                    isOn: Binding(
                        get: { audio.muteSystem },
                        set: { v in model.mutateProject(rebuildAudio: true) { $0.style.audio.muteSystem = v } }
                    )
                )

                KairoToggleRow(
                    "Enhance Voice",
                    subtitle: "Gentle denoise and leveling for microphone audio",
                    isOn: Binding(
                        get: { audio.enhanceMic },
                        set: { v in model.mutateProject(rebuildAudio: true) { $0.style.audio.enhanceMic = v } }
                    )
                )
            }

            KairoInspectorSection("Background Music") {
                if let music = audio.music, !music.isEmpty {
                    HStack {
                        KairoIconView(.music, size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs)
                            .foregroundStyle(ColorTokens.accentPrimary)
                        Text(URL(fileURLWithPath: music).lastPathComponent)
                            .font(TypographyTokens.inspectorLabel)
                            .foregroundStyle(ColorTokens.contentPrimary)
                            .lineLimit(1)
                        Spacer()
                        KairoButton(icon: .x, accessibilityLabel: "Remove Music", variant: .secondary, size: .compact) {
                            model.mutateProject(rebuildAudio: true) { $0.style.audio.music = nil }
                        }
                    }

                    KairoSlider(
                        "Music Volume",
                        value: Binding(
                            get: { audio.musicVolume },
                            set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.audio.musicVolume = v } }
                        ),
                        in: 0...0.5,
                        defaultValue: 0.05,
                        format: { "\(Int(($0 * 100).rounded()))%" },
                        onEditingChanged: { editing in
                            if !editing { model.flushAudioRebuild() }
                        }
                    )
                } else {
                    KairoButton("Add Music Track…", icon: .music, variant: .secondary, size: .compact) {
                        pickMusicFile()
                    }
                }
            }

            KairoInspectorSection("Voice-Over Narration") {
                KairoButton(
                    model.isRecordingVoiceOver
                        ? String(format: "Stop Recording (%.1fs)", model.voiceOverElapsedSeconds)
                        : "Record Voice-Over at Playhead",
                    icon: model.isRecordingVoiceOver ? .stop : .mic,
                    variant: model.isRecordingVoiceOver ? .primary : .secondary,
                    size: .compact
                ) {
                    model.toggleVoiceOverRecording()
                }

                KairoToggleRow(
                    "Duck Recorded Audio",
                    subtitle: "Lower original audio while narration plays",
                    isOn: Binding(
                        get: { audio.duckUnderVoiceover },
                        set: { v in model.mutateProject(rebuildAudio: true) { $0.style.audio.duckUnderVoiceover = v } }
                    )
                )

                if audio.duckUnderVoiceover {
                    KairoSlider(
                        "Ducked Level",
                        value: Binding(
                            get: { audio.duckLevel },
                            set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.audio.duckLevel = v } }
                        ),
                        in: 0...0.8,
                        defaultValue: 0.15,
                        format: { "\(Int(($0 * 100).rounded()))%" },
                        onEditingChanged: { editing in
                            if !editing { model.flushAudioRebuild() }
                        }
                    )
                }

                if !model.project.timeline.voiceovers.isEmpty {
                    VStack(spacing: SpacingTokens.xs) {
                        ForEach(Array(model.project.timeline.voiceovers.enumerated()), id: \.element.id) { idx, vo in
                            HStack {
                                Button {
                                    model.selection = .voiceOver(vo.id)
                                } label: {
                                    VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
                                        Text("Voice-Over \(idx + 1)")
                                            .font(TypographyTokens.inspectorLabel)
                                            .foregroundStyle(ColorTokens.contentPrimary)
                                        Text("\(EditorTimecodeFormatter.timecode(ms: vo.start)) · \(EditorTimecodeFormatter.compactDuration(ms: vo.duration))")
                                            .font(TypographyTokens.monoSmall)
                                            .foregroundStyle(ColorTokens.contentDimmed)
                                    }
                                }
                                .buttonStyle(.plain)

                                Spacer()

                                KairoButton(icon: .trash, accessibilityLabel: "Delete Voice-Over", variant: .secondary, size: .compact) {
                                    model.deleteVoiceOver(id: vo.id)
                                }
                            }
                            .padding(SpacingTokens.sm)
                            .background(ColorTokens.secondary)
                            .clipShape(.rect(cornerRadius: RadiusTokens.xs, style: .continuous))
                        }
                    }
                }
            }
        }
    }

    private func pickMusicFile() {
        let panel = NSOpenPanel()
        panel.title = "Choose Background Music"
        panel.allowedContentTypes = [.audio]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        model.importBackgroundMusic(from: url)
    }
}
