import CoreGraphics

/// Resolves display IDs and enumerates connected displays without hardcoding display `0`.
@MainActor
public protocol DisplayProviding {
    func currentDisplayID() -> UInt32
    func mainDisplayID() -> UInt32
    func availableDisplays() -> [DisplayOption]
}

public extension DisplayProviding {
    func displayOption(for displayID: UInt32) -> DisplayOption? {
        availableDisplays().first { $0.id == displayID }
    }
}
