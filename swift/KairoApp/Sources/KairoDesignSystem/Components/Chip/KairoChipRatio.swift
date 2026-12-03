import CoreGraphics

/// Exported aspect ratios for `KairoChip` variants.
public enum KairoChipRatio: Hashable, Sendable {
    /// Square 1:1 chip (aspect presets, devices, cursor skins, smoothing, clicks, motion).
    case square
    /// Landscape 4:3 chip (wallpapers, gradients).
    case fourByThree
    /// Wide 16:9 chip.
    case sixteenByNine
    /// Custom width-to-height ratio.
    case custom(CGFloat)

    public var aspectRatio: CGFloat {
        switch self {
        case .square: 1.0
        case .fourByThree: 4.0 / 3.0
        case .sixteenByNine: 16.0 / 9.0
        case .custom(let value): max(0.1, value)
        }
    }
}
