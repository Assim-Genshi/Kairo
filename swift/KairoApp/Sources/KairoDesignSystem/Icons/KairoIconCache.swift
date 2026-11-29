import AppKit
import Foundation

/// Thread-safe in-memory cache for bundled Kubai SVG icons rendered as template `NSImage`s.
public final class KairoIconCache: @unchecked Sendable {
    public static let shared = KairoIconCache()

    private let lock = NSLock()
    private var cache: [KairoIcon: NSImage] = [:]

    private init() {}

    /// Loads (or returns cached) template `NSImage` for a bundled Kubai icon.
    public func image(for icon: KairoIcon) -> NSImage? {
        lock.lock()
        if let cached = cache[icon] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        guard let url = Bundle.module.url(forResource: icon.rawValue, withExtension: "svg", subdirectory: "Icons")
            ?? Bundle.module.url(forResource: icon.rawValue, withExtension: "svg"),
            let image = NSImage(contentsOf: url)
        else {
            return nil
        }

        image.isTemplate = true

        lock.lock()
        cache[icon] = image
        lock.unlock()
        return image
    }
}
