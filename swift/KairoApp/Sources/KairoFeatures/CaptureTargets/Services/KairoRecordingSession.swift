import Foundation
import KairoKit

/// Production `CaptureRecordingSession` wrapping Rust's `RecorderHandle`.
public final class KairoRecordingSession: CaptureRecordingSession, @unchecked Sendable {
    private let handle: RecorderHandle

    public init(handle: RecorderHandle) {
        self.handle = handle
    }

    public func stopRecording() async throws -> String {
        let handle = self.handle
        return try await Task.detached(priority: .userInitiated) {
            try handle.stop()
        }.value
    }

    public func cancelRecording() async {
        let handle = self.handle
        await Task.detached(priority: .userInitiated) {
            handle.cancel()
        }.value
    }
}
