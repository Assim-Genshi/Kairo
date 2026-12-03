import Foundation
import KairoDesignSystem
import KeyboardShortcuts

/// Stable identifiers for Recording Toolbar controls (isolated from `KairoCommandCatalog`).
public enum RecordingToolbarCommandID: String, CaseIterable, Hashable, Codable, Sendable {
    case modeFullScreen = "recording.mode-fullscreen"
    case modeWindow = "recording.mode-window"
    case modeArea = "recording.mode-area"
    case toggleMic = "recording.toggle-mic"
    case toggleSystemAudio = "recording.toggle-system-audio"
    case togglePause = "recording.toggle-pause"
    case cancel = "recording.cancel"
    case toggleRecording = "recording.toggle"
}

/// Pure typed action emitted by a Recording Toolbar control.
public enum RecordingToolbarAction: Hashable, Sendable {
    case selectSourceMode(CaptureSourceMode)
    case toggleMic
    case toggleSystemAudio
    case togglePause
    case cancel
    case toggleRecording
}

/// Lightweight command descriptor for Recording Toolbar controls and tooltips.
/// Intentionally separate from `KairoCommandCatalog` so recording-bar controls do not appear in the Command Bar.
public struct RecordingToolbarCommand: Identifiable, Hashable, Sendable, KairoCommandDescriptor {
    public let id: RecordingToolbarCommandID
    public let title: String
    public let alternateTitle: String?
    public let subtitle: String
    public let alternateSubtitle: String?
    public let icon: KairoIcon
    public let alternateIcon: KairoIcon?
    public let shortcutName: KeyboardShortcuts.Name?
    public let action: RecordingToolbarAction

    public var commandIdentifier: String { id.rawValue }

    public init(
        id: RecordingToolbarCommandID,
        title: String,
        alternateTitle: String? = nil,
        subtitle: String? = nil,
        alternateSubtitle: String? = nil,
        icon: KairoIcon,
        alternateIcon: KairoIcon? = nil,
        shortcutName: KeyboardShortcuts.Name? = nil,
        action: RecordingToolbarAction
    ) {
        self.id = id
        self.title = title
        self.alternateTitle = alternateTitle
        self.subtitle = subtitle ?? title
        self.alternateSubtitle = alternateSubtitle ?? alternateTitle
        self.icon = icon
        self.alternateIcon = alternateIcon
        self.shortcutName = shortcutName
        self.action = action
    }
}
