import SwiftUI

/// Non-interactive edge fade scrim that softens hard scroll cutoffs against an opaque surface.
/// Uses solid-color opacity stops (never `Color.clear`) to prevent muddy channel interpolation.
public struct KairoScrollEdgeFadeView: View {
    public enum Edge: Sendable {
        case leading
        case trailing
        case top
        case bottom
    }

    private let edge: Edge
    private let surfaceColor: Color
    private let extent: CGFloat
    private let intensity: CGFloat

    public init(
        edge: Edge,
        surfaceColor: Color = ColorTokens.sidebarColor,
        extent: CGFloat = LayoutTokens.Editor.timelineEdgeFadeWidth,
        intensity: CGFloat = 1.0
    ) {
        self.edge = edge
        self.surfaceColor = surfaceColor
        self.extent = max(0, extent)
        self.intensity = min(max(intensity, 0), 1)
    }

    private var startPoint: UnitPoint {
        switch edge {
        case .leading: .leading
        case .trailing: .trailing
        case .top: .top
        case .bottom: .bottom
        }
    }

    private var endPoint: UnitPoint {
        switch edge {
        case .leading: .trailing
        case .trailing: .leading
        case .top: .bottom
        case .bottom: .top
        }
    }

    public var body: some View {
        let gradient = LinearGradient(
            stops: [
                .init(color: surfaceColor.opacity(1.0), location: 0.0),
                .init(color: surfaceColor.opacity(0.65), location: 0.35),
                .init(color: surfaceColor.opacity(0.0), location: 1.0),
            ],
            startPoint: startPoint,
            endPoint: endPoint
        )

        Group {
            switch edge {
            case .leading, .trailing:
                gradient.frame(width: extent)
            case .top, .bottom:
                gradient.frame(height: extent)
            }
        }
        .opacity(intensity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
