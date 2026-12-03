import Foundation
import KairoDesignSystem

/// Isolated single source of truth for Recording Toolbar controls, icons, shortcuts, and tooltips.
public enum RecordingToolbarCatalog {
    public static let all: [RecordingToolbarCommand] = [
        RecordingToolbarCommand(
            id: .modeFullScreen,
            title: "Full Screen",
            subtitle: "Record an entire display",
            icon: .fullscreen,
            action: .selectSourceMode(.fullScreen)
        ),
        RecordingToolbarCommand(
            id: .modeWindow,
            title: "Window",
            subtitle: "Record a specific application window",
            icon: .appWindowMac,
            action: .selectSourceMode(.window)
        ),
        RecordingToolbarCommand(
            id: .modeArea,
            title: "Area",
            subtitle: "Record a selected screen region",
            icon: .crop,
            action: .selectSourceMode(.area)
        ),
        RecordingToolbarCommand(
            id: .toggleMic,
            title: "Microphone",
            subtitle: "Toggle microphone recording",
            icon: .mic,
            alternateIcon: .micOff,
            action: .toggleMic
        ),
        RecordingToolbarCommand(
            id: .toggleSystemAudio,
            title: "System Audio",
            subtitle: "Toggle system audio recording",
            icon: .volume2,
            alternateIcon: .volumeX,
            action: .toggleSystemAudio
        ),
        RecordingToolbarCommand(
            id: .togglePause,
            title: "Pause Recording",
            alternateTitle: "Resume Recording",
            icon: .pause,
            alternateIcon: .play,
            shortcutName: .recordingTogglePause,
            action: .togglePause
        ),
        RecordingToolbarCommand(
            id: .cancel,
            title: "Cancel",
            subtitle: "Cancel or hide recording toolbar",
            icon: .x,
            action: .cancel
        ),
        RecordingToolbarCommand(
            id: .toggleRecording,
            title: "Start Recording",
            alternateTitle: "Stop",
            subtitle: "Start screen recording",
            alternateSubtitle: "Stop Recording",
            icon: .record,
            alternateIcon: .stop,
            shortcutName: .recordingToggle,
            action: .toggleRecording
        ),
    ]

    private static let byID: [RecordingToolbarCommandID: RecordingToolbarCommand] = {
        Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    }()

    public static func command(for id: RecordingToolbarCommandID) -> RecordingToolbarCommand {
        guard let command = byID[id] else {
            preconditionFailure("Missing RecordingToolbarCatalog entry for \(id.rawValue)")
        }
        return command
    }
}
