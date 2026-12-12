import SwiftUI
import KairoDesignSystem

/// Binds `TourSlideshowView` to live `ThemeSettingsModel` preferences (translucent surfaces,
/// Kubai icon variant, and resolved app icon style).
struct OnboardingTourRootView: View {
    let pages: [TourPage]
    let themeModel: ThemeSettingsModel
    let onFinish: () -> Void
    let onClose: () -> Void

    var body: some View {
        TourSlideshowView(
            pages: pages,
            appIconVariant: themeModel.resolvedAppIconVariant,
            backButtonTitle: OnboardingCopy.backButtonTitle,
            continueButtonTitle: OnboardingCopy.continueButtonTitle,
            finishButtonTitle: OnboardingCopy.finishButtonTitle,
            onFinish: onFinish,
            onClose: onClose
        )
        .kairoTranslucent(themeModel.isTranslucent)
        .kairoIconVariant(themeModel.iconVariant)
    }
}
