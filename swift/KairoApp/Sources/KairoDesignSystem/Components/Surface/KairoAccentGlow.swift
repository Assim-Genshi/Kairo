import SwiftUI

/// Soft blurred `accentSecondary` glow anchored to the bottom edge of its container,
/// giving accent surfaces a mesh-gradient look. Place inside a clipped `.background`.
public struct KairoAccentGlow: View {
    public init() {}

    public var body: some View {
        GeometryReader { proxy in
            let glowHeight = proxy.size.height * SolidStyleTokens.glowHeightFraction
            Ellipse()
                .fill(ColorTokens.accentSecondary)
                .frame(
                    width: proxy.size.width * SolidStyleTokens.glowWidthFraction,
                    height: glowHeight
                )
                .blur(radius: ShadowTokens.glowBlur)
                .position(x: proxy.size.width / 2, y: proxy.size.height)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoAccentGlow") {
    ColorTokens.accentPrimary
        .overlay { KairoAccentGlow() }
        .clipShape(.rect(cornerRadius: RadiusTokens.control, style: .continuous))
        .frame(width: 160, height: LayoutTokens.Controls.regularHeight)
        .padding(SpacingTokens.xl)
}
#endif
