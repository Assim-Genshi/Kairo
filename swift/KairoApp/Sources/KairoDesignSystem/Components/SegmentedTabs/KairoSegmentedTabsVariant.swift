import Foundation

/// Visual container variants for `KairoSegmentedTabs`.
public enum KairoSegmentedTabsVariant: Hashable, Sendable {
    /// Default recessed `ColorTokens.secondary` container with `LayoutTokens.SegmentedTabs.containerInset` padding.
    case contained
    /// Transparent container with no background fill and no outer padding.
    case bare
}
