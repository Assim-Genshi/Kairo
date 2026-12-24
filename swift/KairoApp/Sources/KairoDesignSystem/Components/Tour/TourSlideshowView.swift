import SwiftUI

/// Interactive multi-page onboarding showcase styled with Kairo design tokens and `KairoButton`.
/// Uses a geometry-locked horizontal pager track so forward and backward navigation always slide
/// in the matching physical direction.
public struct TourSlideshowView: View {
    public let pages: [TourPage]
    public let width: CGFloat
    public let height: CGFloat
    public let appIconVariant: KairoAppIconVariant
    public let backButtonTitle: String
    public let continueButtonTitle: String
    public let finishButtonTitle: String
    public let onFinish: () -> Void
    public let onClose: () -> Void

    @State private var currentPageIndex: Int = 0

    @Environment(\.openURL) private var openURL
    @Environment(\.kairoIsTranslucent) private var isTranslucent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        pages: [TourPage],
        width: CGFloat = LayoutTokens.Tour.windowWidth,
        height: CGFloat = LayoutTokens.Tour.windowHeight,
        appIconVariant: KairoAppIconVariant = .light,
        backButtonTitle: String = "Back",
        continueButtonTitle: String = "Continue",
        finishButtonTitle: String = "Get Started",
        onFinish: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        self.pages = pages
        self.width = width
        self.height = height
        self.appIconVariant = appIconVariant
        self.backButtonTitle = backButtonTitle
        self.continueButtonTitle = continueButtonTitle
        self.finishButtonTitle = finishButtonTitle
        self.onFinish = onFinish
        self.onClose = onClose
    }

    private var isLastPage: Bool {
        !pages.isEmpty && currentPageIndex == pages.count - 1
    }

    public var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                pagerTrack
                footerControls
            }
            .frame(width: width, height: height, alignment: .top)

            KairoButton(
                icon: .x,
                accessibilityLabel: "Close Tour",
                variant: .secondary,
                size: .compact
            ) {
                onClose()
            }
            .padding(SpacingTokens.lg)
        }
        .frame(width: width, height: height)
        .ignoresSafeArea()
        .background { cardBackground }
        .clipShape(.rect(cornerRadius: RadiusTokens.card, style: .continuous))
        .kairoReflectionBorder(cornerRadius: RadiusTokens.card)
        .onKeyPress(.leftArrow) {
            handleBackAction()
            return .handled
        }
        .onKeyPress(.rightArrow) {
            if !isLastPage {
                handlePrimaryAction()
            }
            return .handled
        }
        .onKeyPress(.escape) {
            onClose()
            return .handled
        }
    }

    @ViewBuilder
    private var pagerTrack: some View {
        if pages.isEmpty {
            Spacer(minLength: 0)
        } else {
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(pages.enumerated()), id: \.element.id) { index, page in
                    slideColumn(for: page)
                        .frame(minWidth: width, maxWidth: width, maxHeight: .infinity, alignment: .top)
                        .accessibilityHidden(index != currentPageIndex)
                }
            }
            .fixedSize(horizontal: true, vertical: false)
            .offset(x: -CGFloat(currentPageIndex) * width)
            .frame(minWidth: width, maxWidth: width, maxHeight: .infinity, alignment: .topLeading)
            .clipped()
            .animation(
                reduceMotion ? nil : AnimationTokens.toolbarMorph,
                value: currentPageIndex
            )
        }
    }

    private var cardBackground: some View {
        ZStack {
            if isTranslucent {
                VisualEffectBackground(cornerRadius: RadiusTokens.card)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }

            ColorTokens.primary
                .opacity(isTranslucent ? TranslucentStyleTokens.tintValue : 1.0)
        }
        .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isTranslucent)
    }

    @ViewBuilder
    private func slideColumn(for page: TourPage) -> some View {
        VStack(spacing: 0) {
            TourSlideArtworkView(
                page: page,
                width: width,
                appIconVariant: appIconVariant
            )

            VStack(spacing: SpacingTokens.sm) {
                Text(page.title)
                    .font(TypographyTokens.settingsPageTitle)
                    .foregroundStyle(ColorTokens.contentPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)

                Text(page.description)
                    .font(TypographyTokens.controlLabelCompact)
                    .foregroundStyle(ColorTokens.contentSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(SpacingTokens.xs)
                    .frame(maxWidth: LayoutTokens.Tour.descriptionMaxWidth)
                    .fixedSize(horizontal: false, vertical: true)

                if !page.actions.isEmpty {
                    HStack(spacing: SpacingTokens.sm) {
                        ForEach(page.actions) { action in
                            KairoButton(
                                action.title,
                                icon: action.icon,
                                variant: action.variant,
                                size: .compact
                            ) {
                                perform(action)
                            }
                            .disabled(action.isDisabled)
                            .opacity(action.isDisabled ? OpacityTokens.disabled : 1.0)
                        }
                    }
                    .padding(.top, SpacingTokens.xs)
                }
            }
            .padding(.top, SpacingTokens.sm)
            .padding(.horizontal, SpacingTokens.xl)
        }
    }

    private var footerControls: some View {
        VStack(spacing: SpacingTokens.md) {
            if pages.count > 1 {
                TourPageIndicatorsView(
                    pageCount: pages.count,
                    currentPageIndex: currentPageIndex,
                    onSelectPage: selectPage
                )
            }

            HStack(spacing: SpacingTokens.md) {
                if currentPageIndex > 0 {
                    KairoButton(
                        backButtonTitle,
                        icon: .chevronLeft,
                        variant: .secondary,
                        size: .regular,
                        minWidth: LayoutTokens.Tour.backButtonMinWidth
                    ) {
                        handleBackAction()
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }

                KairoButton(
                    isLastPage ? finishButtonTitle : continueButtonTitle,
                    icon: isLastPage ? .check : .chevronRight,
                    iconPlacement: isLastPage ? .leading : .trailing,
                    variant: .primary,
                    size: .regular,
                    minWidth: LayoutTokens.Tour.primaryButtonMinWidth
                ) {
                    handlePrimaryAction()
                }
            }
            .animation(
                reduceMotion ? nil : AnimationTokens.interactiveSpring,
                value: currentPageIndex
            )
        }
        .padding(.bottom, SpacingTokens.xl)
    }

    private func selectPage(_ index: Int) {
        guard !pages.isEmpty else { return }
        let clamped = min(max(index, 0), pages.count - 1)
        guard clamped != currentPageIndex else { return }
        currentPageIndex = clamped
    }

    private func handlePrimaryAction() {
        guard !pages.isEmpty else {
            onFinish()
            return
        }
        if currentPageIndex < pages.count - 1 {
            currentPageIndex += 1
        } else {
            onFinish()
        }
    }

    private func handleBackAction() {
        guard currentPageIndex > 0 else { return }
        currentPageIndex -= 1
    }

    private func perform(_ action: TourPageAction) {
        if let handler = action.handler {
            handler()
        }
        if let url = action.url {
            openURL(url)
        }
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("TourSlideshowView") {
    TourSlideshowView(
        pages: [
            TourPage(
                id: "welcome",
                imageName: "tour-welcome",
                fallbackIcon: .sparkles,
                prefersAppIconFallback: true,
                title: "Welcome to Kairo",
                description: "Native macOS screen recorder and product-video editor built for smooth demos and fast export."
            ),
            TourPage(
                id: "support",
                imageName: "tour-support",
                fallbackIcon: .heart,
                title: "Help Shape Kairo",
                description: "Kairo is free and open source. Support development or report issues to help improve it.",
                actions: [
                    TourPageAction(id: "support", title: "Support Kairo", icon: .heart, variant: .secondary),
                    TourPageAction(id: "issue", title: "Report an Issue", icon: .externalLink, variant: .secondary),
                ]
            ),
        ],
        onFinish: {},
        onClose: {}
    )
    .padding(SpacingTokens.xl)
    .background(ColorTokens.secondary)
}
#endif
