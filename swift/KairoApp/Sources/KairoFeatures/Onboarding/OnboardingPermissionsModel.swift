import Foundation
import KairoDesignSystem
import Observation

/// Tracks Screen Recording permission state for the onboarding tour and exposes a reactive `TourPageAction`.
@Observable
@MainActor
public final class OnboardingPermissionsModel {
    public private(set) var isScreenRecordingGranted = false
    public private(set) var hasRequestedScreenRecording = false
    public private(set) var isRequestingScreenRecording = false

    @ObservationIgnored private let permissions: any CapturePermissionChecking

    public init(permissions: any CapturePermissionChecking = CapturePermissionService()) {
        self.permissions = permissions
        refresh()
    }

    public func refresh() {
        let granted = permissions.preflight(needsMicrophone: false) == .ready
        isScreenRecordingGranted = granted
        if granted {
            hasRequestedScreenRecording = false
        }
    }

    public func performScreenRecordingAction() async {
        guard !isScreenRecordingGranted, !isRequestingScreenRecording else { return }

        if hasRequestedScreenRecording {
            permissions.openScreenRecordingSettings()
            return
        }

        isRequestingScreenRecording = true
        let granted = await permissions.requestScreenRecording()
        isRequestingScreenRecording = false

        refresh()
        if !granted && !isScreenRecordingGranted {
            hasRequestedScreenRecording = true
        }
    }

    public func screenRecordingAction() -> TourPageAction {
        if isScreenRecordingGranted {
            return TourPageAction(
                id: "screen-recording-permission",
                title: OnboardingCopy.screenRecordingGrantedButtonTitle,
                icon: .check,
                variant: .secondary,
                isDisabled: true
            )
        }

        if hasRequestedScreenRecording {
            return TourPageAction(
                id: "screen-recording-permission",
                title: OnboardingCopy.openScreenRecordingSettingsButtonTitle,
                icon: .externalLink,
                variant: .secondary,
                handler: { [weak self] in
                    guard let self else { return }
                    Task { await self.performScreenRecordingAction() }
                }
            )
        }

        return TourPageAction(
            id: "screen-recording-permission",
            title: OnboardingCopy.allowScreenRecordingButtonTitle,
            icon: .monitor,
            variant: .secondary,
            isDisabled: isRequestingScreenRecording,
            handler: { [weak self] in
                guard let self else { return }
                Task { await self.performScreenRecordingAction() }
            }
        )
    }
}
