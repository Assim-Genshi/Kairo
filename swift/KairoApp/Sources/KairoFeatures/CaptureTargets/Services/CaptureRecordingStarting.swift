import Foundation
import KairoKit

/// Starts new `CaptureRecordingSession` instances off the main actor.
public protocol CaptureRecordingStarting: Sendable {
    func startRecording(options: RecordOptionsDto) async throws -> any CaptureRecordingSession
}
