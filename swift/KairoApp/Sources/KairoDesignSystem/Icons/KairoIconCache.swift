import AppKit
import KubaiIcons
import SwiftUI

/// In-memory cache for Kubai Line Icons rendered as template `NSImage`s for both AppKit
/// surfaces (e.g. menu bar) and fast static SwiftUI `KairoIconView` rendering.
@MainActor
public final class KairoIconCache {
    public static let shared = KairoIconCache()

    private struct CacheKey: Hashable {
        let icon: KairoIcon
        let size: CGFloat
        let strokeWidth: Double
        let variant: KubaiLineVariant
        let scale: CGFloat
    }

    private var cache: [CacheKey: NSImage] = [:]

    private init() {}

    /// Renders (or returns cached) template `NSImage` for a Kubai icon.
    public func image(
        for icon: KairoIcon,
        size: CGFloat = LayoutTokens.Controls.regularIconSize,
        strokeWidth: Double = 1.75,
        variant: KubaiLineVariant = .fill
    ) -> NSImage? {
        let scale = NSScreen.main?.backingScaleFactor ?? 2.0
        let key = CacheKey(
            icon: icon,
            size: size,
            strokeWidth: strokeWidth,
            variant: variant,
            scale: scale
        )
        if let cached = cache[key] {
            return cached
        }

        let image: NSImage?
        switch variant {
        case .outline, .fill:
            let renderer = ImageRenderer(
                content: KubaiLineIcon(
                    icon,
                    progress: 0,
                    size: size,
                    strokeWidth: strokeWidth,
                    variant: variant,
                    color: .black
                )
            )
            renderer.scale = scale
            image = renderer.nsImage
        case .lineDuo, .solidTint:
            let renderer = ImageRenderer(
                content: KubaiLineIcon(
                    icon,
                    progress: 0,
                    size: size,
                    strokeWidth: strokeWidth,
                    variant: variant,
                    color: .white,
                    background: .black
                )
                .luminanceToAlpha()
            )
            renderer.scale = scale
            image = renderer.nsImage
        }

        KairoIconCatalogLoader.shared.markReadySynchronously()

        guard let image else {
            return nil
        }

        image.size = NSSize(width: size, height: size)
        image.isTemplate = true
        cache[key] = image
        return image
    }
}
