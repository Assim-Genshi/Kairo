import AppKit
import SwiftUI
import KairoDesignSystem

/// Owns the lifecycle and bottom-center screen positioning of the floating recording toolbar panel.
@MainActor
public final class RecordingToolbarPanelController {
    private let model: RecordingToolbarModel
    private let themeModel: ThemeSettingsModel
    private let panel: FloatingToolbarPanel
    private let visibilityState: ToolbarVisibilityState
    private let overlayController: PickerOverlayController
    private let coordinator: CaptureSelectionCoordinator
    nonisolated(unsafe) private var defaultObservers: [NSObjectProtocol] = []
    nonisolated(unsafe) private var workspaceObservers: [NSObjectProtocol] = []

    deinit {
        for observer in defaultObservers {
            NotificationCenter.default.removeObserver(observer)
        }
        for observer in workspaceObservers {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
    }

    public init(
        visibilityState: ToolbarVisibilityState,
        themeModel: ThemeSettingsModel? = nil
    ) {
        let resolvedThemeModel = themeModel ?? ThemeSettingsModel()
        self.visibilityState = visibilityState
        self.themeModel = resolvedThemeModel

        let panel = FloatingToolbarPanel(contentRect: .zero)
        let displayService = DisplayService { [weak panel] in
            panel?.screen ?? NSScreen.main ?? NSScreen.screens.first
        }
        let permissionService = CapturePermissionService()
        let windowCatalog = WindowCatalogService()
        let overlayController = PickerOverlayController(themeModel: resolvedThemeModel)
        let coordinator = CaptureSelectionCoordinator(
            catalog: windowCatalog,
            permissions: permissionService,
            presenter: overlayController,
            displayProvider: displayService
        )
        self.overlayController = overlayController
        self.coordinator = coordinator

        let model = RecordingToolbarModel(
            permissions: permissionService,
            displayProvider: displayService,
            windowCatalog: windowCatalog,
            preferencesStore: CapturePreferencesStore(),
            recordingStarter: KairoRecordingStarter(),
            coordinator: coordinator
        ) {
            visibilityState.hide()
        }
        self.model = model
        self.panel = panel

        let hostingView = FirstMouseHostingView(
            rootView: RecordingToolbarRootView(
                model: model,
                themeModel: resolvedThemeModel,
                onLayoutChange: { [weak self] in
                    self?.resizeKeepingBottomAnchored()
                }
            )
        )
        let fittingSize = hostingView.fittingSize
        panel.setContentSize(fittingSize)
        panel.contentView = hostingView

        installEnvironmentObservers()

        visibilityState.bind { [weak self] isVisible in
            self?.applyVisibility(isVisible)
        }
    }

    public func show() {
        visibilityState.show()
    }

    public func close() {
        visibilityState.hide()
    }

    private func applyVisibility(_ isVisible: Bool) {
        if isVisible {
            positionAtBottomCenter()
            panel.orderFrontRegardless()
            model.refreshTargets(force: true)
            model.setLiveTargetMonitoringActive(true)
        } else {
            model.setLiveTargetMonitoringActive(false)
            coordinator.dismissOverlays()
            panel.orderOut(nil)
        }
    }

    private func installEnvironmentObservers() {
        let defaultCenter = NotificationCenter.default
        let appActive = defaultCenter.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.visibilityState.isVisible else { return }
                self.model.refreshTargets(force: false)
            }
        }
        let screenParams = defaultCenter.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.model.refreshDisplays()
            }
        }
        let panelScreen = defaultCenter.addObserver(
            forName: NSWindow.didChangeScreenNotification,
            object: panel,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.model.refreshDisplays()
            }
        }
        defaultObservers = [appActive, screenParams, panelScreen]

        let workspaceCenter = NSWorkspace.shared.notificationCenter
        let workspaceNotifications: [NSNotification.Name] = [
            NSWorkspace.didActivateApplicationNotification,
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
            NSWorkspace.didHideApplicationNotification,
            NSWorkspace.didUnhideApplicationNotification
        ]
        workspaceObservers = workspaceNotifications.map { name in
            workspaceCenter.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, self.visibilityState.isVisible else { return }
                    self.model.refreshWindows(force: false)
                }
            }
        }
    }

    private func positionAtBottomCenter() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        if let hostingView = panel.contentView {
            let size = hostingView.fittingSize
            if size.width > 0, size.height > 0 {
                panel.setContentSize(size)
            }
        }
        let visible = screen.visibleFrame
        let size = panel.frame.size
        let x = visible.midX - (size.width / 2)
        let y = visible.minY + SpacingTokens.Screen.toolbarBottomOffset - SpacingTokens.Screen.shadowCanvasPadding
        panel.setFrameOrigin(NSPoint(x: x.rounded(), y: y.rounded()))
    }

    private func resizeKeepingBottomAnchored() {
        guard let hostingView = panel.contentView else { return }
        hostingView.layoutSubtreeIfNeeded()
        let newSize = hostingView.fittingSize
        guard newSize.width > 0, newSize.height > 0 else { return }
        let oldFrame = panel.frame
        let newOrigin = NSPoint(
            x: (oldFrame.midX - (newSize.width / 2)).rounded(),
            y: oldFrame.minY
        )
        panel.setFrame(NSRect(origin: newOrigin, size: newSize), display: true)
    }
}

private struct RecordingToolbarRootView: View {
    let model: RecordingToolbarModel
    let themeModel: ThemeSettingsModel
    let onLayoutChange: () -> Void

    var body: some View {
        RecordingToolbarView(model: model)
            .kairoTranslucent(themeModel.isTranslucent)
            .onChange(of: model.hintBanner) { _, _ in
                onLayoutChange()
            }
            .onChange(of: model.sourceMode) { _, _ in
                onLayoutChange()
            }
            .onChange(of: model.selectedDisplayID) { _, _ in
                onLayoutChange()
            }
            .onChange(of: model.activeWindowTarget) { _, _ in
                onLayoutChange()
            }
    }
}
