import Foundation

/// Result of checking macOS TCC permissions prior to picking or recording.
public enum CapturePermissionPreflight: Equatable, Sendable {
    case ready
    case missingScreenRecording
    case missingMicrophone
}
