import SwiftUI

public extension View {
    /// Attaches a floating `KairoTooltipView` bubble with an optional informational
    /// label and/or compact keyboard shortcut key caps.
    ///
    /// Presented by `KairoTooltipHostView` at the window root so bubbles are never
    /// clipped by ancestor containers.
    ///
    /// - Parameters:
    ///   - text: Informational label shown on the leading side.
    ///   - shortcut: Keyboard shortcut string shown on the trailing side (for example `"⌘["`).
    ///   - edge: Preferred edge of the anchor. Defaults to `.bottom`.
    ///   - offset: Distance between the anchor and the bubble. Defaults to `LayoutTokens.Tooltip.offset`.
    func kairoTooltip(
        _ text: String? = nil,
        shortcut: String? = nil,
        edge: KairoTooltipEdge = .bottom,
        offset: CGFloat? = nil
    ) -> some View {
        modifier(
            KairoTooltipModifier(
                text: text,
                shortcut: shortcut,
                edge: edge,
                offset: offset ?? LayoutTokens.Tooltip.offset
            )
        )
    }
}
