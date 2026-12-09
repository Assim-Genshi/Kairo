import SwiftUI

/// Light/dark flat-3D solid-component surface accents (top catchlight & subtle depth bevel).
public enum SolidStyleTokens {
    public static let accentTopHighlight = Color.white.opacity(0.22)
    public static let accentBottomShade = Color.black.opacity(0.18)

    public static let surfaceTopHighlight = Color.adaptive(
        light: 0xFFFFFF,
        lightOpacity: 0.70,
        dark: 0xFFFFFF,
        darkOpacity: 0.08
    )

    public static let surfaceBottomShade = Color.adaptive(
        light: 0x000000,
        lightOpacity: 0.05,
        dark: 0x000000,
        darkOpacity: 0.40
    )

    public static let bevelGradientLocations: (start: UnitPoint, end: UnitPoint) = (.top, .bottom)

    // MARK: - Reflection Border

    /// Top-edge tone for neutral reflection borders (crisp subtle edge in light mode, restrained catchlight in dark mode).
    public static let reflectionTop = Color.adaptive(
        light: 0x000000,
        lightOpacity: 0.08,
        dark: 0xFFFFFF,
        darkOpacity: 0.14
    )

    /// Bottom-edge tone for neutral reflection borders.
    public static let reflectionBottom = Color.adaptive(
        light: 0x000000,
        lightOpacity: 0.20,
        dark: 0xFFFFFF,
        darkOpacity: 0.06
    )

    /// Low-opacity top-edge catchlight for accent-filled surfaces (primary button), lightening the accent underneath.
    public static let accentReflectionTop = Color.white.opacity(0.22)

    /// Bottom-edge tone for accent-filled surfaces.
    public static let accentReflectionBottom = Color.black.opacity(0.16)

    /// Where (0...1, top → bottom) the reflection has fully faded into the bottom border tone.
    public static let reflectionFadeLocation: CGFloat = 0.6

    /// Metal-like border: bright at the top edge, quickly fading into the regular border tone.
    public static func reflectionGradient(top: Color, bottom: Color) -> LinearGradient {
        LinearGradient(
            stops: [
                .init(color: top, location: 0.0),
                .init(color: bottom, location: reflectionFadeLocation),
                .init(color: bottom, location: 1.0),
            ],
            startPoint: bevelGradientLocations.start,
            endPoint: bevelGradientLocations.end
        )
    }

    // MARK: - Depth Shade

    /// Vertical shade laid over a solid fill so the current color stays on top and darkens toward the bottom.
    public static let depthShade = LinearGradient(
        colors: [Color.black.opacity(0.0), surfaceBottomShade],
        startPoint: bevelGradientLocations.start,
        endPoint: bevelGradientLocations.end
    )

    // MARK: - Accent Glow

    /// Glow ellipse width as a fraction of the button width.
    public static let glowWidthFraction: CGFloat = 0.7

    /// Glow ellipse height as a fraction of the button height.
    public static let glowHeightFraction: CGFloat = 0.85
}
