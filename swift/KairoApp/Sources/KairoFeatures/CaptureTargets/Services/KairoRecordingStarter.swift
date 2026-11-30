import Foundation
import KairoKit

/// Production `CaptureRecordingStarting` launching `RecorderHandle` off the main actor.
public struct KairoRecordingStarter: CaptureRecordingStarting {
    public init() {}

    public func startRecording(options: RecordOptionsDto) async throws -> any CaptureRecordingSession {
        let handle = try await Task.detached(priority: .userInitiated) {
            try RecorderHandle.start(options: options)
        }.value
        return KairoRecordingSession(handle: handle)
    }
}
