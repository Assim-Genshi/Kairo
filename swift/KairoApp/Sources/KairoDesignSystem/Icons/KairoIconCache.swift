import AppKit
import Foundation

/// Thread-safe in-memory cache for bundled Kubai SVG icons rendered as template `NSImage`s.
public final class KairoIconCache: @unchecked Sendable {
    public static let shared = KairoIconCache()

    private let lock = NSLock()
    private var cache: [KairoIcon: NSImage] = [:]

    /// Resolves the design system's SwiftPM resource bundle from `Contents/Resources` when running
    /// inside a standalone `.app` bundle, falling back to SwiftPM's `Bundle.module` for CLI/test runs.
    private static let resourceBundle: Bundle = {
        let bundleName = "KairoApp_KairoDesignSystem.bundle"
        if let resourceURL = Bundle.main.resourceURL,
           let bundle = Bundle(url: resourceURL.appendingPathComponent(bundleName))
        {
            return bundle
        }
        return Bundle.module
    }()

    private init() {}

    /// Loads (or returns cached) template `NSImage` for a bundled Kubai icon.
    public func image(for icon: KairoIcon) -> NSImage? {
        lock.lock()
        if let cached = cache[icon] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        guard let url = Self.resourceBundle.url(forResource: icon.rawValue, withExtension: "svg", subdirectory: "Icons")
            ?? Self.resourceBundle.url(forResource: icon.rawValue, withExtension: "svg"),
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
