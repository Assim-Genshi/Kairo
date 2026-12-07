import AppKit
import Foundation

/// In-memory cache loading Kairo's pre-baked high-DPI Kubai Line template PNGs
/// from `KairoDesignSystem`'s `Resources/Icons` bundle with zero runtime JSON decoding.
@MainActor
public final class KairoIconCache {
    public static let shared = KairoIconCache()

    private struct AssetKey: Hashable {
        let icon: KairoIcon
        let variant: KairoIconVariant
    }

    private struct SizedKey: Hashable {
        let icon: KairoIcon
        let variant: KairoIconVariant
        let size: CGFloat
    }

    private var baseCGImageCache: [AssetKey: CGImage] = [:]
    private var sizedImageCache: [SizedKey: NSImage] = [:]

    private init() {}

    /// Loads (or returns cached) template `NSImage` for a locally baked Kubai Line icon.
    public func image(
        for icon: KairoIcon,
        size: CGFloat = LayoutTokens.Controls.regularIconSize,
        strokeWidth: Double = 1.75,
        variant: KairoIconVariant = .fill
    ) -> NSImage? {
        let _ = strokeWidth
        let sizedKey = SizedKey(icon: icon, variant: variant, size: size)
        if let cached = sizedImageCache[sizedKey] {
            return cached
        }

        guard let cgImage = loadBaseCGImage(for: icon, variant: variant) else {
            return nil
        }

        let image = NSImage(cgImage: cgImage, size: NSSize(width: size, height: size))
        image.isTemplate = true
        sizedImageCache[sizedKey] = image
        return image
    }

    private func loadBaseCGImage(for icon: KairoIcon, variant: KairoIconVariant) -> CGImage? {
        let assetKey = AssetKey(icon: icon, variant: variant)
        if let cached = baseCGImageCache[assetKey] {
            return cached
        }

        guard let url = Bundle.module.url(
            forResource: icon.rawValue,
            withExtension: "png",
            subdirectory: "Icons/\(variant.rawValue)"
        ),
            let data = try? Data(contentsOf: url),
            let rep = NSBitmapImageRep(data: data),
            let cgImage = rep.cgImage
        else {
            return nil
        }

        baseCGImageCache[assetKey] = cgImage
        return cgImage
    }
}
