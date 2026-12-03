import SwiftUI

/// The edge of an anchor view where a floating `KairoTooltipView` is placed.
public enum KairoTooltipEdge: Sendable, CaseIterable, Hashable {
    /// Above the anchor, horizontally centered.
    case top

    /// Below the anchor, horizontally centered.
    case bottom

    /// To the left of the anchor, vertically centered.
    case leading

    /// To the right of the anchor, vertically centered.
    case trailing

    /// Anchor point used for the scale transition toward the anchor view.
    var transitionAnchor: UnitPoint {
        switch self {
        case .top: .bottom
        case .bottom: .top
        case .leading: .trailing
        case .trailing: .leading
        }
    }
}
