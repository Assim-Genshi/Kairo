import Foundation

/// Pure millisecond formatting helpers shared by the Editor toolbar, timeline ruler, and inspectors.
public enum EditorTimecodeFormatter {
    /// Formats milliseconds as `MM:SS.d` (e.g. `01:24.3`).
    public static func timecode(ms: Double) -> String {
        let clamped = max(0, ms.isFinite ? ms : 0)
        let totalTenths = Int((clamped / 100.0).rounded(.down))
        let tenths = totalTenths % 10
        let totalSeconds = totalTenths / 10
        let seconds = totalSeconds % 60
        let minutes = totalSeconds / 60
        return String(format: "%02d:%02d.%d", minutes, seconds, tenths)
    }

    /// Formats milliseconds compactly for timeline ruler ticks (`0:00`, `0:15`, `1:02.5`).
    public static func rulerTick(ms: Double, includeTenths: Bool = false) -> String {
        let clamped = max(0, ms.isFinite ? ms : 0)
        if includeTenths {
            let totalTenths = Int((clamped / 100.0).rounded())
            let tenths = totalTenths % 10
            let totalSeconds = totalTenths / 10
            let seconds = totalSeconds % 60
            let minutes = totalSeconds / 60
            return tenths == 0
                ? String(format: "%d:%02d", minutes, seconds)
                : String(format: "%d:%02d.%d", minutes, seconds, tenths)
        }
        let totalSeconds = Int((clamped / 1000.0).rounded())
        let seconds = totalSeconds % 60
        let minutes = totalSeconds / 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    /// Formats milliseconds with zero-padded minutes for centered timeline ruler labels (`00:00`, `00:05`, `01:02.5`).
    public static func rulerPaddedTick(ms: Double, includeTenths: Bool = false) -> String {
        let clamped = max(0, ms.isFinite ? ms : 0)
        if includeTenths {
            let totalTenths = Int((clamped / 100.0).rounded())
            let tenths = totalTenths % 10
            let totalSeconds = totalTenths / 10
            let seconds = totalSeconds % 60
            let minutes = totalSeconds / 60
            return tenths == 0
                ? String(format: "%02d:%02d", minutes, seconds)
                : String(format: "%02d:%02d.%d", minutes, seconds, tenths)
        }
        let totalSeconds = Int((clamped / 1000.0).rounded())
        let seconds = totalSeconds % 60
        let minutes = totalSeconds / 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    /// Formats a duration in seconds as `0.8s`, `12.4s`, or `1m 14s`.
    public static func compactDuration(ms: Double) -> String {
        let secs = max(0, ms / 1000.0)
        if secs < 60 {
            return String(format: "%.1fs", secs)
        }
        let whole = Int(secs.rounded(.down))
        return "\(whole / 60)m \(whole % 60)s"
    }

    /// Formats bytes as `12.4 MB` / `820 KB`.
    public static func fileSize(bytes: UInt64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(bytes))
    }
}
