import AppKit
import Foundation

/// Loads Kairo's bundled brand assets (menu bar vector logo and Dock app icon variants)
/// from `KairoDesignSystem`'s `Resources/Assets` directory.
@MainActor
public enum KairoBrandAssets {
    private static let logoResourceName = "kairo-logo"
    private static let logoSubdirectory = "Assets"
    private static let appIconsSubdirectory = "Assets/icons"
    private static let showcaseSubdirectory = "Assets/showcase"
    private static let showcaseExtensions = ["png", "webp", "jpg", "jpeg"]
    private static let appIconPreviewResourceName = "icon_32x32@2x"

    private static var appIconCache: [KairoAppIconVariant: NSImage] = [:]
    private static var appIconPreviewCache: [KairoAppIconVariant: NSImage] = [:]
    private static var logoCache: [CGFloat: NSImage] = [:]
    private static var showcaseCache: [String: NSImage] = [:]

    /// Returns the bundled macOS `.icns` image for the given app icon variant.
    public static func appIconImage(for variant: KairoAppIconVariant) -> NSImage? {
        if let cached = appIconCache[variant] {
            return cached
        }
        guard let url = Bundle.module.url(
            forResource: variant.assetName,
            withExtension: "icns",
            subdirectory: appIconsSubdirectory
        ),
            let image = NSImage(contentsOf: url)
        else {
            return nil
        }
        appIconCache[variant] = image
        return image
    }

    /// Returns the bundled `icon_32x32@2x.png` thumbnail from the variant's `.iconset` directory.
    public static func appIconPreviewImage(for variant: KairoAppIconVariant) -> NSImage? {
        if let cached = appIconPreviewCache[variant] {
            return cached
        }
        guard let url = Bundle.module.url(
            forResource: appIconPreviewResourceName,
            withExtension: "png",
            subdirectory: "\(appIconsSubdirectory)/\(variant.assetName).iconset"
        ),
            let image = NSImage(contentsOf: url)
        else {
            return nil
        }
        appIconPreviewCache[variant] = image
        return image
    }

    /// Returns a crisp vector template `NSImage` rendered from `Assets/kairo-logo.svg`
    /// at the requested square point size.
    public static func logoImage(size: CGFloat) -> NSImage? {
        if let cached = logoCache[size] {
            return cached.copy() as? NSImage ?? cached
        }
        guard let url = Bundle.module.url(
            forResource: logoResourceName,
            withExtension: "svg",
            subdirectory: logoSubdirectory
        ),
            let image = KairoSVGVectorLoader.templateImage(
                from: url,
                size: NSSize(width: size, height: size)
            )
        else {
            return nil
        }
        logoCache[size] = image
        return image.copy() as? NSImage ?? image
    }

    /// Returns a crisp vector template `NSImage` rendered from `Assets/kairo-logo.svg`
    /// for use in the macOS menu bar status item.
    public static func statusBarLogoImage(size: CGFloat = LayoutTokens.MenuBar.iconSize) -> NSImage? {
        logoImage(size: size)
    }

    /// Loads an optional onboarding showcase image from `Assets/showcase`.
    /// Checks `<name>-dark` / `<name>-light` first when `isDark` is provided,
    /// then falls back to `<name>` across `.png`, `.webp`, `.jpg`, and `.jpeg`.
    public static func showcaseImage(named name: String, isDark: Bool? = nil) -> NSImage? {
        guard !name.isEmpty else { return nil }

        var candidates: [String] = []
        if let isDark {
            candidates.append("\(name)-\(isDark ? "dark" : "light")")
        }
        candidates.append(name)

        for candidate in candidates {
            if let cached = showcaseCache[candidate] {
                return cached
            }
            for ext in showcaseExtensions {
                if let url = Bundle.module.url(
                    forResource: candidate,
                    withExtension: ext,
                    subdirectory: showcaseSubdirectory
                ),
                    let image = NSImage(contentsOf: url)
                {
                    showcaseCache[candidate] = image
                    return image
                }
            }
        }
        return nil
    }
}
