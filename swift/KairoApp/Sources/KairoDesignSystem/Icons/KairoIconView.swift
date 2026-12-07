import SwiftUI

/// Renders a locally baked Kubai Line icon tinted by the active `foregroundStyle`.
///
/// Icons are pre-baked as high-DPI template PNGs in `KairoDesignSystem/Resources/Icons/`
/// via `./scripts/sync-icons.sh`, so they render immediately on the first frame with
/// zero runtime JSON catalog decoding.
public struct KairoIconView: View {
    public let icon: KairoIcon
    public let size: CGFloat
    public let strokeWidth: Double
    public let variant: KairoIconVariant?

    @Environment(\.kairoIconVariant) private var environmentVariant

    public init(
        _ icon: KairoIcon,
        size: CGFloat = LayoutTokens.Controls.regularIconSize,
        strokeWidth: Double = 1.75,
        variant: KairoIconVariant? = nil
    ) {
        self.icon = icon
        self.size = size
        self.strokeWidth = strokeWidth
        self.variant = variant
    }

    private var resolvedVariant: KairoIconVariant {
        variant ?? environmentVariant
    }

    public var body: some View {
        Group {
            if let image = KairoIconCache.shared.image(
                for: icon,
                size: size,
                strokeWidth: strokeWidth,
                variant: resolvedVariant
            ) {
                Image(nsImage: image)
                    .renderingMode(.template)
                    .resizable()
                    .interpolation(.high)
            } else {
                Color.clear
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
