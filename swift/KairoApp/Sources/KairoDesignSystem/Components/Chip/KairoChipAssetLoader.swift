import AppKit
import Foundation

/// Loads bundled chip preview images from `KairoDesignSystem`'s `Resources/Assets` directory.
enum KairoChipAssetLoader {
    private static let supportedExtensions = ["png", "pdf", "jpg", "jpeg", "webp"]

    static func image(named name: String, in folder: String) -> NSImage? {
        let subdirectory = "Assets/\(folder)"
        for ext in supportedExtensions {
            if let url = Bundle.module.url(forResource: name, withExtension: ext, subdirectory: subdirectory),
               let image = NSImage(contentsOf: url)
            {
                return image
            }
        }
        return nil
    }
}
