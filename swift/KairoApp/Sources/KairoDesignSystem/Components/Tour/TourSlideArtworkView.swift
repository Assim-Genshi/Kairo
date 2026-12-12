import AppKit
import SwiftUI

/// Top artwork stage for a single tour slide.
/// Loads an optional showcase image from `Assets/showcase` (with light/dark support)
/// or renders a clean flat Kairo fallback, and fades the bottom edge of the image/placeholder
/// container into the window background via an alpha mask.
public struct TourSlideArtworkView: View {
    public let page: TourPage
    public let width: CGFloat
    public let appIconVariant: KairoAppIconVariant

    @Environment(\.colorScheme) private var colorScheme

    public init(
        page: TourPage,
        width: CGFloat = LayoutTokens.Tour.windowWidth,
        appIconVariant: KairoAppIconVariant = .light
    ) {
        self.page = page
        self.width = width
        self.appIconVariant = appIconVariant
    }

    public var body: some View {
        if let showcaseImage = KairoBrandAssets.showcaseImage(
            named: page.imageName,
            isDark: colorScheme == .dark
        ) {
            Color.clear
                .overlay {
                    Image(nsImage: showcaseImage)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fill)
                }
                .frame(width: width, height: LayoutTokens.Tour.artworkHeight)
                .clipped()
                .mask { bottomFadeMask }
        } else if page.prefersAppIconFallback,
                  let appIcon = KairoBrandAssets.appIconImage(for: appIconVariant)
        {
            Color.clear
                .overlay {
                    Image(nsImage: appIcon)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(
                            width: LayoutTokens.Tour.appIconSize,
                            height: LayoutTokens.Tour.appIconSize
                        )
                }
                .frame(width: width, height: LayoutTokens.Tour.artworkHeight)
        } else {
            ZStack {
                ColorTokens.secondary

                VStack(spacing: SpacingTokens.md) {
                    ZStack {
                        RoundedRectangle(cornerRadius: RadiusTokens.card, style: .continuous)
                            .fill(ColorTokens.primary)
                            .frame(
                                width: LayoutTokens.Tour.placeholderIconSize + SpacingTokens.xxl,
                                height: LayoutTokens.Tour.placeholderIconSize + SpacingTokens.xxl
                            )
                            .kairoReflectionBorder(cornerRadius: RadiusTokens.card)

                        KairoIconView(page.fallbackIcon, size: LayoutTokens.Tour.placeholderIconSize)
                            .foregroundStyle(ColorTokens.accentPrimary)
                    }

                    Text(page.imageName)
                        .font(TypographyTokens.monoSmall)
                        .foregroundStyle(ColorTokens.contentDimmed)
                }
                .padding(.bottom, SpacingTokens.md)
            }
            .frame(width: width, height: LayoutTokens.Tour.artworkHeight)
            .clipped()
            .mask { bottomFadeMask }
        }
    }

    private var bottomFadeMask: some View {
        LinearGradient(
            stops: [
                .init(color: .black, location: 0.0),
                .init(color: .black, location: 0.62),
                .init(color: .clear, location: 1.0),
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}
