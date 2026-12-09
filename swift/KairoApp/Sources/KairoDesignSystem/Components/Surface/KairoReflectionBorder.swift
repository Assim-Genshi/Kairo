import SwiftUI

private struct KairoReflectionBorderModifier: ViewModifier {
    let cornerRadius: CGFloat
    let top: Color
    let bottom: Color
    let isVisible: Bool

    @Environment(\.colorScheme) private var colorScheme

    private var strokeWidth: CGFloat {
        colorScheme == .dark ? BorderTokens.darkReflectionBorder : BorderTokens.hairlineBorder
    }

    func body(content: Content) -> some View {
        content.overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    SolidStyleTokens.reflectionGradient(top: top, bottom: bottom),
                    lineWidth: strokeWidth
                )
                .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
                .opacity(isVisible ? 1.0 : 0.0)
                .allowsHitTesting(false)
        }
    }
}

public extension View {
    /// Overlays an inner "reflection" border: crisp subtle top edge fading into the lower bevel tone.
    /// Uses `0.5pt` in light mode and `1pt` in dark mode.
    /// - Parameters:
    ///   - cornerRadius: Continuous corner radius of the bordered shape.
    ///   - top: Top-edge reflection tone.
    ///   - bottom: Border tone the reflection fades into.
    ///   - isVisible: Fades the whole border in/out (animate via the caller's `.animation`).
    func kairoReflectionBorder(
        cornerRadius: CGFloat,
        top: Color = SolidStyleTokens.reflectionTop,
        bottom: Color = SolidStyleTokens.reflectionBottom,
        isVisible: Bool = true
    ) -> some View {
        modifier(
            KairoReflectionBorderModifier(
                cornerRadius: cornerRadius,
                top: top,
                bottom: bottom,
                isVisible: isVisible
            )
        )
    }
}
