import Foundation

/// Layout orientation for `KairoSegmentedTabs`.
public enum KairoSegmentedTabsAxis: Hashable, Sendable {
    /// Horizontal row of tabs (default).
    case horizontal
    /// Vertical column of tabs with stacked icon-above-label layout (e.g. sidebar rail).
    case vertical
}
