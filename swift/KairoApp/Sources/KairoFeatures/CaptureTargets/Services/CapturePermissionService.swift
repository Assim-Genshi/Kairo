import AppKit
import Foundation
import KairoKit

/// Concrete TCC permission service backed by `KairoClient` and macOS Privacy Settings deep-links.
public struct CapturePermissionService: CapturePermissionChecking {
    public init() {}

    public func preflight(needsMicrophone: Bool) -> CapturePermissionPreflight {
        let status = KairoClient.permissions()
        if status.screenRecording != .granted {
            return .missingScreenRecording
        }
        if needsMicrophone && status.microphone != .granted {
            return .missingMicrophone
        }
        return .ready
    }

    public func requestScreenRecording() async -> Bool {
        await Task.detached(priority: .userInitiated) {
            KairoClient.request(.screenRecording).screenRecording == .granted
        }.value
    }

    public func requestMicrophone() async -> Bool {
        await Task.detached(priority: .userInitiated) {
            KairoClient.request(.microphone).microphone == .granted
        }.value
    }

    @MainActor
    public func openScreenRecordingSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    @MainActor
    public func openMicrophoneSettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
