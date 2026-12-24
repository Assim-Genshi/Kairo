import Foundation
import KairoDesignSystem

/// Coordinates Kairo's first-launch onboarding show tour, completion persistence, and replay.
@MainActor
public final class OnboardingManager {
    public static let hasCompletedTourKey = "kairo.onboarding.hasCompletedTour"

    private let themeModel: ThemeSettingsModel
    private let userDefaults: UserDefaults
    private let tourController: TourWindowController
    private let permissionsModel: OnboardingPermissionsModel

    public init(
        themeModel: ThemeSettingsModel,
        userDefaults: UserDefaults = .standard,
        tourController: TourWindowController? = nil,
        permissions: any CapturePermissionChecking = CapturePermissionService()
    ) {
        self.themeModel = themeModel
        self.userDefaults = userDefaults
        self.tourController = tourController ?? TourWindowController()
        self.permissionsModel = OnboardingPermissionsModel(permissions: permissions)
    }

    public var hasCompletedTour: Bool {
        userDefaults.bool(forKey: Self.hasCompletedTourKey)
    }

    public var isPresentingTour: Bool {
        tourController.isPresented
    }

    /// Shows the onboarding show tour on first launch if the user has not completed it yet.
    public func showTourIfNeeded() {
        guard !hasCompletedTour else { return }
        showTour()
    }

    /// Presents (or brings to front) Kairo's onboarding show tour.
    public func showTour() {
        permissionsModel.refresh()
        tourController.present(
            width: LayoutTokens.Tour.windowWidth,
            height: LayoutTokens.Tour.windowHeight,
            onClose: { [weak self] in
                self?.markTourCompleted()
            }
        ) { [weak self, themeModel, permissionsModel] in
            OnboardingTourRootView(
                themeModel: themeModel,
                permissionsModel: permissionsModel,
                onFinish: {
                    self?.markTourCompleted()
                    self?.tourController.close()
                },
                onClose: {
                    self?.markTourCompleted()
                    self?.tourController.close()
                }
            )
        }
    }

    public func markTourCompleted() {
        userDefaults.set(true, forKey: Self.hasCompletedTourKey)
    }

    /// Clears the completion flag so the tour will present again on next launch.
    public func resetOnboarding() {
        userDefaults.set(false, forKey: Self.hasCompletedTourKey)
    }

    /// Builds Kairo's ordered showcase slides, ending with the Support / Report Issue slide.
    public static func makePages(recordActions: [TourPageAction] = []) -> [TourPage] {
        var supportActions: [TourPageAction] = []
        if let supportURL = SettingsAboutTabView.supportURL {
            supportActions.append(
                TourPageAction(
                    id: "support-kairo",
                    title: OnboardingCopy.supportButtonTitle,
                    icon: .heart,
                    variant: .secondary,
                    url: supportURL
                )
            )
        }
        if let issuesURL = SettingsAboutTabView.issuesURL {
            supportActions.append(
                TourPageAction(
                    id: "report-issue",
                    title: OnboardingCopy.reportIssueButtonTitle,
                    icon: .externalLink,
                    variant: .secondary,
                    url: issuesURL
                )
            )
        }

        return [
            TourPage(
                id: "welcome",
                imageName: "tour-welcome",
                fallbackIcon: .sparkles,
                prefersAppIconFallback: true,
                title: OnboardingCopy.welcomeTitle,
                description: OnboardingCopy.welcomeDescription
            ),
            TourPage(
                id: "record",
                imageName: "tour-record",
                fallbackIcon: .record,
                title: OnboardingCopy.recordTitle,
                description: OnboardingCopy.recordDescription,
                actions: recordActions
            ),
            TourPage(
                id: "editor",
                imageName: "tour-editor",
                fallbackIcon: .wandSparkles,
                title: OnboardingCopy.editorTitle,
                description: OnboardingCopy.editorDescription
            ),
            TourPage(
                id: "timeline",
                imageName: "tour-timeline",
                fallbackIcon: .film,
                title: OnboardingCopy.timelineTitle,
                description: OnboardingCopy.timelineDescription
            ),
            TourPage(
                id: "support",
                imageName: "tour-support",
                fallbackIcon: .heart,
                title: OnboardingCopy.supportTitle,
                description: OnboardingCopy.supportDescription,
                actions: supportActions
            ),
        ]
    }
}
