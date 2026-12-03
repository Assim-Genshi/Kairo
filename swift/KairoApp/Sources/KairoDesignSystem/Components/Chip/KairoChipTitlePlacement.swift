import Foundation

/// Controls whether and where a chip displays its title label.
public enum KairoChipTitlePlacement: Hashable, Sendable {
    /// No visible title label (title is still used for accessibility).
    case noTitle
    /// Displays the title centered below the chip tile.
    case outside
}
