import CoreGraphics
import Foundation

/// Magnetic snapping for playhead scrubbing, block movement, and edge trimming.
public enum TimelineSnapEngine {
    public struct Result: Equatable, Sendable {
        public let valueMs: Double
        public let didSnap: Bool

        public init(valueMs: Double, didSnap: Bool) {
            self.valueMs = valueMs
            self.didSnap = didSnap
        }
    }

    /// Snaps `candidateMs` to the closest anchor in `targetsMs` if within `thresholdPx` in `space`.
    public static func snap(
        candidateMs: Double,
        targetsMs: [Double],
        in space: TimelineCoordinateSpace,
        thresholdPx: CGFloat = 7
    ) -> Result {
        guard !targetsMs.isEmpty, space.pixelsPerMs > 0 else {
            return Result(valueMs: candidateMs, didSnap: false)
        }
        let thresholdMs = Double(thresholdPx / space.pixelsPerMs)
        var bestTarget: Double?
        var bestDistance = thresholdMs

        for target in targetsMs {
            let distance = abs(candidateMs - target)
            if distance <= bestDistance {
                bestDistance = distance
                bestTarget = target
            }
        }

        if let bestTarget {
            return Result(valueMs: bestTarget, didSnap: true)
        }
        return Result(valueMs: candidateMs, didSnap: false)
    }
}
