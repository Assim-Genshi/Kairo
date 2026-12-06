import KubaiIcons
import SwiftUI

/// Renders a native Kubai Line Icon tinted by the active `foregroundStyle`.
///
/// Uses `KairoIconCache` to serve cached template bitmaps instead of recreating
/// `TimelineView` + `Canvas` per icon render, and preserves exact layout bounds while
/// `KairoIconCatalogLoader` decodes the vector catalog asynchronously on startup.
public struct KairoIconView: View {
    public let icon: KairoIcon
    public let size: CGFloat
    public let strokeWidth: Double
    public let variant: KubaiLineVariant?

    @Environment(\.kairoIconVariant) private var environmentVariant
    private let catalogLoader = KairoIconCatalogLoader.shared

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
        Group {
            if catalogLoader.isWarmingAsync {
                Color.clear
            } else if let cached = KairoIconCache.shared.image(
                for: icon,
                size: size,
                strokeWidth: strokeWidth,
                variant: resolvedVariant
            ) {
                Image(nsImage: cached)
                    .renderingMode(.template)
                    .resizable()
                    .interpolation(.high)
            } else {
                Rectangle()
                    .fill(.foreground)
                    .mask {
                        KubaiLineIcon(
                            icon,
                            progress: 0,
                            size: size,
                            strokeWidth: strokeWidth,
                            variant: resolvedVariant,
                            color: .black
                        )
                    }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
