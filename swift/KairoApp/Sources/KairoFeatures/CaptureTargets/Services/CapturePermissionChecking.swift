import Foundation

/// Abstraction over macOS screen/microphone permission checks for testability.
public protocol CapturePermissionChecking: Sendable {
    func preflight(needsMicrophone: Bool) -> CapturePermissionPreflight
    func requestScreenRecording() async -> Bool
    func requestMicrophone() async -> Bool
    @MainActor func openScreenRecordingSettings()
    @MainActor func openMicrophoneSettings()
}
