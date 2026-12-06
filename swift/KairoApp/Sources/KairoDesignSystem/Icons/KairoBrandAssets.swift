import AppKit
import Foundation

/// Loads Kairo's bundled brand assets (menu bar vector logo and Dock app icon variants)
/// from `KairoDesignSystem`'s `Resources/Assets` directory.
@MainActor
public enum KairoBrandAssets {
    private static let logoResourceName = "kairo-logo"
    private static let logoSubdirectory = "Assets"
    private static let appIconsSubdirectory = "Assets/icons"

    private static var appIconCache: [KairoAppIconVariant: NSImage] = [:]
    private static var logoCache: [CGFloat: NSImage] = [:]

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

    /// Returns a crisp vector template `NSImage` rendered from `Assets/kairo-logo.svg`
    /// for use in the macOS menu bar status item.
    public static func statusBarLogoImage(size: CGFloat = LayoutTokens.MenuBar.iconSize) -> NSImage? {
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
}
