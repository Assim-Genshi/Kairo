import AppKit
import SwiftUI
import KairoDesignSystem

/// Binds `TourSlideshowView` to live `ThemeSettingsModel` preferences (translucent surfaces,
/// Kubai icon variant, and resolved app icon style) and Screen Recording permission state.
struct OnboardingTourRootView: View {
    let themeModel: ThemeSettingsModel
    let permissionsModel: OnboardingPermissionsModel
    let onFinish: () -> Void
    let onClose: () -> Void

    var body: some View {
        TourSlideshowView(
            pages: OnboardingManager.makePages(
                recordActions: [permissionsModel.screenRecordingAction()]
            ),
            appIconVariant: themeModel.resolvedAppIconVariant,
            backButtonTitle: OnboardingCopy.backButtonTitle,
            continueButtonTitle: OnboardingCopy.continueButtonTitle,
            finishButtonTitle: OnboardingCopy.finishButtonTitle,
            onFinish: onFinish,
            onClose: onClose
        )
        .kairoTranslucent(themeModel.isTranslucent)
        .kairoIconVariant(themeModel.iconVariant)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            permissionsModel.refresh()
        }
    }
}
