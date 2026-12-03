import Foundation
import KairoKit

/// Live export progress and completion state observed by the Export sheet and quick-export actions.
public enum EditorExportState: Equatable, Sendable {
    case idle
    case exporting(progress: Double, startedAt: Date, outputPath: String)
    case succeeded(ExportStatsDto)
    case failed(String)

    public var isExporting: Bool {
        if case .exporting = self { return true }
        return false
    }

    public var progress: Double {
        if case .exporting(let progress, _, _) = self { return progress }
        return 0
    }

    public var etaText: String? {
        guard case .exporting(let progress, let startedAt, _) = self, progress > 0.03 else {
            return nil
        }
        let elapsed = Date().timeIntervalSince(startedAt)
        guard elapsed > 0.4 else { return nil }
        let remaining = max(0, elapsed * ((1.0 - progress) / progress))
        if remaining < 60 {
            return String(format: "~%.0fs left", remaining)
        }
        let mins = Int(remaining) / 60
        let secs = Int(remaining) % 60
        return "~\(mins)m \(secs)s left"
    }
}
