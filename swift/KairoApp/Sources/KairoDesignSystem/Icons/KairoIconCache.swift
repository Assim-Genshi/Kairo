import AppKit
import KubaiIcons
import SwiftUI

/// In-memory cache for Kubai Line Icons rendered as template `NSImage`s for AppKit surfaces (e.g. menu bar).
@MainActor
public final class KairoIconCache {
    public static let shared = KairoIconCache()

    private struct CacheKey: Hashable {
        let icon: KairoIcon
        let size: CGFloat
        let strokeWidth: Double
    }

    private var cache: [CacheKey: NSImage] = [:]

    private init() {}

    /// Renders (or returns cached) template `NSImage` for a Kubai icon.
    public func image(
        for icon: KairoIcon,
        size: CGFloat = LayoutTokens.Controls.regularIconSize,
        strokeWidth: Double = 1.75
    ) -> NSImage? {
        let key = CacheKey(icon: icon, size: size, strokeWidth: strokeWidth)
        if let cached = cache[key] {
            return cached
        }

        let view = KubaiLineIcon(
            icon,
            progress: 0,
            size: size,
            strokeWidth: strokeWidth,
            variant: .fill,
            color: .black
        )
        let renderer = ImageRenderer(content: view)
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2.0
        guard let image = renderer.nsImage else {
            return nil
        }

        image.size = NSSize(width: size, height: size)
        image.isTemplate = true
        cache[key] = image
        return image
    }
}
