import SwiftUI

public extension View {
    /// Overlays a vertical shade so the view's current color stays on top and darkens toward the bottom.
    /// - Parameters:
    ///   - cornerRadius: Continuous corner radius of the shaded shape.
    ///   - isVisible: Fades the shade in/out (animate via the caller's `.animation`).
    func kairoDepthShade(cornerRadius: CGFloat, isVisible: Bool = true) -> some View {
        overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(SolidStyleTokens.depthShade)
                .opacity(isVisible ? 1.0 : 0.0)
                .allowsHitTesting(false)
        }
    }
}
