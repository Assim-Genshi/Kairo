import SwiftUI

public extension View {
    /// Overlays an inner hairline "reflection" border: low-opacity highlight at the top edge
    /// that lightens the surface color underneath, fading into the regular border tone below.
    /// - Parameters:
    ///   - cornerRadius: Continuous corner radius of the bordered shape.
    ///   - top: Translucent top-edge catchlight tone.
    ///   - bottom: Border tone the reflection fades into.
    ///   - isVisible: Fades the whole border in/out (animate via the caller's `.animation`).
    func kairoReflectionBorder(
        cornerRadius: CGFloat,
        top: Color = SolidStyleTokens.reflectionTop,
        bottom: Color = ColorTokens.borderPrimary,
        isVisible: Bool = true
    ) -> some View {
        overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    SolidStyleTokens.reflectionGradient(top: top, bottom: bottom),
                    lineWidth: BorderTokens.hairlineBorder
                )
                .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
                .opacity(isVisible ? 1.0 : 0.0)
                .allowsHitTesting(false)
        }
    }
}
