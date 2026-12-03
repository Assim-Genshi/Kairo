import KubaiIcons
import SwiftUI

/// Renders a native Kubai Line Icon tinted by the active `foregroundStyle`.
public struct KairoIconView: View {
    public let icon: KairoIcon
    public let size: CGFloat
    public let strokeWidth: Double
    public let variant: KubaiLineVariant?

    @Environment(\.kairoIconVariant) private var environmentVariant

    public init(
        _ icon: KairoIcon,
        size: CGFloat = LayoutTokens.Controls.regularIconSize,
        strokeWidth: Double = 1.75,
        variant: KubaiLineVariant? = nil
    ) {
        self.icon = icon
        self.size = size
        self.strokeWidth = strokeWidth
        self.variant = variant
    }

    private var resolvedVariant: KubaiLineVariant {
        variant ?? environmentVariant
    }

    public var body: some View {
        Rectangle()
            .fill(.foreground)
            .frame(width: size, height: size)
            .mask {
                iconMask
            }
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var iconMask: some View {
        switch resolvedVariant {
        case .outline, .fill:
            KubaiLineIcon(
                icon,
                progress: 0,
                size: size,
                strokeWidth: strokeWidth,
                variant: resolvedVariant,
                color: .black
            )
        case .lineDuo, .solidTint:
            KubaiLineIcon(
                icon,
                progress: 0,
                size: size,
                strokeWidth: strokeWidth,
                variant: resolvedVariant,
                color: .white,
                background: .black
            )
            .luminanceToAlpha()
        }
    }
}
