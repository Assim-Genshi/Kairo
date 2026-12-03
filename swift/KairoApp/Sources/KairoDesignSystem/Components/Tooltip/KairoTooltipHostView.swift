import SwiftUI

/// Window-level layer that renders the active `KairoTooltipView` above chrome and
/// panels so tooltip bubbles are never clipped by sidebars, toolbars, or cards.
///
/// Place once as the topmost layer in a root `ZStack`:
///
/// ```swift
/// ZStack {
///     MainContent()
///     KairoTooltipHostView()
/// }
/// ```
///
/// The host is click-through and hidden from accessibility because the anchor
/// control itself carries the accessible label.
public struct KairoTooltipHostView: View {
    @State private var presenter = KairoTooltipPresenter.shared

    @State private var hostFrame: CGRect = .zero
    @State private var hostWindowNumber: Int = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init() {}

    public var body: some View {
        let presentation = presenter.presentation
        let placement = presentation ?? presenter.lastPresentation

        GeometryReader { proxy in
            if let placement,
               placement.windowNumber == hostWindowNumber,
               hostFrame != .zero {
                let anchor = placement.localAnchor(in: hostFrame)

                if anchor.intersects(CGRect(origin: .zero, size: proxy.size)) {
                    KairoTooltipPlacementLayout(
                        anchor: anchor,
                        edge: placement.edge,
                        offset: placement.offset,
                        margin: LayoutTokens.Tooltip.windowMargin
                    ) {
                        if let presentation {
                            KairoTooltipView(
                                text: presentation.text,
                                shortcut: presentation.shortcut
                            )
                            .fixedSize()
                            .id(presentation.id)
                            .transition(
                                presentationTransition(for: presentation.edge)
                            )
                        }
                    }
                }
            }
        }
        .background {
            KairoTooltipWindowProbe { frame, windowNumber in
                hostFrame = frame
                hostWindowNumber = windowNumber
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func presentationTransition(for edge: KairoTooltipEdge) -> AnyTransition {
        guard !reduceMotion else { return .opacity }

        return .opacity.combined(
            with: .scale(
                scale: AnimationTokens.tooltipPresentationScale,
                anchor: edge.transitionAnchor
            )
        )
    }
}
