import SwiftUI

/// Places a tooltip bubble beside its anchor and clamps it inside the host bounds.
///
/// The bubble flips to the opposite edge when its preferred side would overflow
/// the host window, then clamps to the window margins when neither side fits.
struct KairoTooltipPlacementLayout: Layout {
    /// Anchor frame in the host's top-left-origin coordinate space.
    let anchor: CGRect

    /// Preferred placement edge.
    let edge: KairoTooltipEdge

    /// Distance between the anchor edge and the bubble.
    let offset: CGFloat

    /// Minimum clearance kept between the bubble and the host edges.
    let margin: CGFloat

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        CGSize(
            width: proposal.width ?? 0,
            height: proposal.height ?? 0
        )
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        guard !subviews.isEmpty else { return }

        for bubble in subviews {
            let size = bubble.sizeThatFits(.unspecified)
            let origin = resolvedOrigin(for: size, in: bounds)

            bubble.place(
                at: origin,
                anchor: .topLeading,
                proposal: ProposedViewSize(size)
            )
        }
    }
}

private extension KairoTooltipPlacementLayout {
    func resolvedOrigin(for size: CGSize, in bounds: CGRect) -> CGPoint {
        let minX = bounds.minX + margin
        let minY = bounds.minY + margin
        let maxX = bounds.maxX - size.width - margin
        let maxY = bounds.maxY - size.height - margin

        var origin = desiredOrigin(for: size)

        switch edge {
        case .bottom:
            if origin.y > maxY, anchor.minY - offset - size.height >= minY {
                origin.y = anchor.minY - offset - size.height
            }
        case .top:
            if origin.y < minY, anchor.maxY + offset + size.height <= maxY {
                origin.y = anchor.maxY + offset
            }
        case .trailing:
            if origin.x > maxX, anchor.minX - offset - size.width >= minX {
                origin.x = anchor.minX - offset - size.width
            }
        case .leading:
            if origin.x < minX, anchor.maxX + offset + size.width <= maxX {
                origin.x = anchor.maxX + offset
            }
        }

        return CGPoint(
            x: clamp(origin.x, lower: minX, upper: maxX),
            y: clamp(origin.y, lower: minY, upper: maxY)
        )
    }

    func desiredOrigin(for size: CGSize) -> CGPoint {
        switch edge {
        case .bottom:
            CGPoint(
                x: anchor.midX - size.width / 2,
                y: anchor.maxY + offset
            )
        case .top:
            CGPoint(
                x: anchor.midX - size.width / 2,
                y: anchor.minY - offset - size.height
            )
        case .trailing:
            CGPoint(
                x: anchor.maxX + offset,
                y: anchor.midY - size.height / 2
            )
        case .leading:
            CGPoint(
                x: anchor.minX - offset - size.width,
                y: anchor.midY - size.height / 2
            )
        }
    }

    func clamp(_ value: CGFloat, lower: CGFloat, upper: CGFloat) -> CGFloat {
        guard upper >= lower else { return lower }

        return min(max(value, lower), upper)
    }
}
