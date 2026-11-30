import Foundation
import KairoKit

/// Active recording session abstraction so `RecordingToolbarModel` stays decoupled and testable.
public protocol CaptureRecordingSession: Sendable {
    func stopRecording() async throws -> String
    func cancelRecording() async
}
