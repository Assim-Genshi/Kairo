import Foundation

/// Resolved target handed to the recording engine.
public enum CaptureTarget: Equatable, Hashable, Sendable {
    case display(UInt32)
    case window(PickedWindow)
    case area(AreaSelection)
}
