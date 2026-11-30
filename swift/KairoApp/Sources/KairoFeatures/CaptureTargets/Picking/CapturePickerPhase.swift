import Foundation

/// Active selection state of the capture picker flow.
public enum CapturePickerPhase: Equatable, Sendable {
    case idle
    case pickingWindow(recordAfter: Bool)
    case pickingArea(recordAfter: Bool)

    public var isActive: Bool {
        self != .idle
    }
}
