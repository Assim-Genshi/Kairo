import SwiftUI

/// Renders Kairo's bundled vector mark (`Assets/kairo-logo.svg`) tinted by the active `foregroundStyle`.
public struct KairoLogoView: View {
    public let size: CGFloat

    public init(size: CGFloat = LayoutTokens.Controls.compactIconSize) {
        self.size = size
    }

    public var body: some View {
        Group {
            if let image = KairoBrandAssets.logoImage(size: size) {
                Image(nsImage: image)
                    .renderingMode(.template)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
            } else {
                Color.clear
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("KairoLogoView") {
    HStack(spacing: SpacingTokens.xs) {
        KairoLogoView(size: LayoutTokens.Controls.compactIconSize)
            .foregroundStyle(ColorTokens.accentPrimary)

        Text("kairo")
            .font(TypographyTokens.windowTitle)
            .foregroundStyle(ColorTokens.contentPrimary)
    }
    .padding(SpacingTokens.lg)
    .background(ColorTokens.primary)
}
#endif
