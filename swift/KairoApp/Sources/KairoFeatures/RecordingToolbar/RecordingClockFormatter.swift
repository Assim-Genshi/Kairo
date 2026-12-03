import Foundation

/// Formats elapsed recording durations (`MM:SS` or `H:MM:SS`, matching `kairo-engine::capture::record::clock`)
/// and countdown phases for display inside `KairoRecordingTimer`.
public enum RecordingClockFormatter {
    public static func format(seconds: Double) -> String {
        guard seconds.isFinite, seconds > 0 else {
            return "00:00"
        }
        let total = Int(seconds.rounded(.down))
        let hours = total / 3600
        let minutes = (total / 60) % 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%02d:%02d", minutes, secs)
    }

    public static func label(for phase: RecordingToolbarPhase) -> String {
        switch phase {
        case .idle, .starting:
            return "00:00"
        case .countdown(let secondsRemaining):
            return "\(max(1, secondsRemaining))"
        case .recording(let elapsedSeconds), .paused(let elapsedSeconds):
            return format(seconds: elapsedSeconds)
        }
    }
}
