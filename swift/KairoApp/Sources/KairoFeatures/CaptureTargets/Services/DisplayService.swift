import AppKit
import CoreGraphics

/// Maps `NSScreen` instances to `CGDirectDisplayID` values and resolves connected displays.
@MainActor
public final class DisplayService: DisplayProviding {
    private let screenProvider: () -> NSScreen?

    public init(screenProvider: @escaping () -> NSScreen? = { NSScreen.main ?? NSScreen.screens.first }) {
        self.screenProvider = screenProvider
    }

    public func currentDisplayID() -> UInt32 {
        if let screen = screenProvider(), let id = Self.displayID(for: screen) {
            return id
        }
        return mainDisplayID()
    }

    public func mainDisplayID() -> UInt32 {
        CGMainDisplayID()
    }

    public func availableDisplays() -> [DisplayOption] {
        let mainID = mainDisplayID()
        let entries: [(id: UInt32, screen: NSScreen, isMain: Bool)] = NSScreen.screens.compactMap { screen in
            guard let id = Self.displayID(for: screen) else { return nil }
            return (id: id, screen: screen, isMain: id == mainID)
        }
        .sorted { lhs, rhs in
            if lhs.isMain != rhs.isMain {
                return lhs.isMain
            }
            if lhs.screen.frame.minX != rhs.screen.frame.minX {
                return lhs.screen.frame.minX < rhs.screen.frame.minX
            }
            return lhs.screen.frame.minY < rhs.screen.frame.minY
        }

        var nameCounts: [String: Int] = [:]
        for entry in entries {
            nameCounts[entry.screen.localizedName, default: 0] += 1
        }

        var seenByName: [String: Int] = [:]
        return entries.map { entry in
            let baseName = entry.screen.localizedName.isEmpty ? "Display" : entry.screen.localizedName
            let displayName: String
            if (nameCounts[baseName] ?? 0) > 1 {
                let index = (seenByName[baseName] ?? 0) + 1
                seenByName[baseName] = index
                displayName = "\(baseName) \(index)"
            } else {
                displayName = baseName
            }

            return DisplayOption(
                id: entry.id,
                name: displayName,
                widthPoints: Int(entry.screen.frame.width.rounded()),
                heightPoints: Int(entry.screen.frame.height.rounded()),
                isMain: entry.isMain
            )
        }
    }

    public static func displayID(for screen: NSScreen) -> UInt32? {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        guard let number = screen.deviceDescription[key] as? NSNumber else {
            return nil
        }
        return number.uint32Value
    }

    public static func screenUnderPointer() -> NSScreen? {
        let location = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(location, $0.frame, false) }
            ?? NSScreen.main
            ?? NSScreen.screens.first
    }
}
