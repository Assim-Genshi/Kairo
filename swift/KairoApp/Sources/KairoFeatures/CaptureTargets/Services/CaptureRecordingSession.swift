import Foundation
import KairoKit

/// Active recording session abstraction so `RecordingToolbarModel` stays decoupled and testable.
public protocol CaptureRecordingSession: Sendable {
    func elapsedSeconds() -> Double
    func hasFrames() -> Bool
    func isPaused() -> Bool
    func togglePause() -> Bool
    func stopRecording() async throws -> String
    func cancelRecording() async
}

public extension CaptureRecordingSession {
    func elapsedSeconds() -> Double { 0 }
    func hasFrames() -> Bool { true }
    func isPaused() -> Bool { false }
    func togglePause() -> Bool { false }
}
