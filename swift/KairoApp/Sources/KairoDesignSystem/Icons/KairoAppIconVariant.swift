import Foundation

/// Concrete bundled macOS app icon `.icns` variants stored under `Resources/Assets/icons/`.
public enum KairoAppIconVariant: String, CaseIterable, Hashable, Sendable {
    case light
    case lightFlat = "light-flat"
    case dark

    /// File stem inside `Resources/Assets/icons/` (without the `.icns` extension).
    public var assetName: String { rawValue }
}
