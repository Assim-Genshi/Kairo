import Foundation

/// Action associated with a floating status/permission hint pill above the toolbar.
public enum CaptureHintActionKind: Equatable, Sendable {
    case openScreenRecordingSettings
    case openMicrophoneSettings

    public var buttonTitle: String {
        switch self {
        case .openScreenRecordingSettings, .openMicrophoneSettings:
            "Open Settings"
        }
    }
}
