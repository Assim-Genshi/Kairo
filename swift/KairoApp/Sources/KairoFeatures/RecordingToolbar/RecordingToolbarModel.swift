import Foundation
import Observation
import KairoDesignSystem
import KairoKit

/// Observable state and KairoCore actions backing the floating bottom recording toolbar.
@Observable
@MainActor
public final class RecordingToolbarModel {
    public var sourceMode: CaptureSourceMode = .fullScreen {
        didSet {
            guard sourceMode != oldValue, !isRestoring else { return }
            persistPreferences()
            updateLiveMonitoring()
        }
    }

    /// Optional explicit display ID override for Full Screen mode (nil = display the toolbar is on).
    public var selectedDisplayID: UInt32? {
        didSet {
            guard selectedDisplayID != oldValue, !isRestoring else { return }
            persistPreferences()
        }
    }

    public var isMicEnabled = false {
        didSet {
            guard isMicEnabled != oldValue, !isRestoring else { return }
            persistPreferences()
        }
    }

    public var isSystemAudioEnabled = true {
        didSet {
            guard isSystemAudioEnabled != oldValue, !isRestoring else { return }
            persistPreferences()
        }
    }

    /// Key-press logging requires Input Monitoring permission; off until enabled in advanced settings.
    public var isKeyLoggingEnabled = false
    public private(set) var isRecording = false
    public private(set) var isStarting = false
    public var hintBanner: CaptureHintBanner?

    public private(set) var availableDisplays: [DisplayOption] = []
    public private(set) var availableWindows: [PickableWindow] = []
    public private(set) var isScreenRecordingAuthorized = false

    @ObservationIgnored private var activeSession: (any CaptureRecordingSession)?
    @ObservationIgnored private var isRevertingMode = false
    @ObservationIgnored private var isRestoring = false
    @ObservationIgnored private var isLiveMonitoringRequested = false
    @ObservationIgnored private var windowRefreshTask: Task<Void, Never>?
    @ObservationIgnored private var liveMonitoringTask: Task<Void, Never>?
    @ObservationIgnored private var lastWindowRefreshAt: ContinuousClock.Instant?

    @ObservationIgnored private let permissions: any CapturePermissionChecking
    @ObservationIgnored private let displayProvider: any DisplayProviding
    @ObservationIgnored private let windowCatalog: any WindowCataloging
    @ObservationIgnored private let preferencesStore: any CapturePreferencesStoring
    @ObservationIgnored private let recordingStarter: any CaptureRecordingStarting
    @ObservationIgnored private let coordinator: CaptureSelectionCoordinator?
    @ObservationIgnored private let onClose: () -> Void

    public init(
        permissions: any CapturePermissionChecking = CapturePermissionService(),
        displayProvider: (any DisplayProviding)? = nil,
        windowCatalog: any WindowCataloging = WindowCatalogService(),
        preferencesStore: (any CapturePreferencesStoring)? = nil,
        recordingStarter: any CaptureRecordingStarting = KairoRecordingStarter(),
        coordinator: CaptureSelectionCoordinator? = nil,
        onClose: @escaping () -> Void
    ) {
        self.permissions = permissions
        self.displayProvider = displayProvider ?? DisplayService()
        self.windowCatalog = windowCatalog
        self.preferencesStore = preferencesStore ?? CapturePreferencesStore()
        self.recordingStarter = recordingStarter
        self.coordinator = coordinator
        self.onClose = onClose
        restorePreferences()
        bindCoordinator()
        refreshDisplays()
        isScreenRecordingAuthorized = permissions.preflight(needsMicrophone: false) == .ready
    }

    public var activeWindowTarget: PickedWindow? {
        coordinator?.selectedWindow
    }

    public var activeAreaTarget: AreaSelection? {
        coordinator?.selectedArea
    }

    public var effectiveDisplayID: UInt32 {
        if let selectedDisplayID,
           availableDisplays.isEmpty || availableDisplays.contains(where: { $0.id == selectedDisplayID }) {
            return selectedDisplayID
        }
        return displayProvider.currentDisplayID()
    }

    public var activeDisplayLabel: String {
        if let match = availableDisplays.first(where: { $0.id == effectiveDisplayID }) {
            return match.name
        }
        return availableDisplays.first?.name ?? "Current Display"
    }

    public var activeWindowLabel: String {
        activeWindowTarget?.displayLabel ?? "Choose Window"
    }

    public var hasSelectedWindow: Bool {
        activeWindowTarget != nil
    }

    public func modeChanged(from oldMode: CaptureSourceMode, to newMode: CaptureSourceMode) {
        guard !isRevertingMode else { return }
        hintBanner = nil
        persistPreferences()
        switch newMode {
        case .fullScreen:
            refreshDisplays()
        case .window:
            refreshWindows(force: true)
        case .area:
            refreshDisplays()
        }
        coordinator?.handleModeChange(from: oldMode, to: newMode)
        updateLiveMonitoring()
    }

    public func reselectMode(_ mode: CaptureSourceMode) {
        guard !isRecording, !isStarting else { return }
        hintBanner = nil
        if mode == .fullScreen || mode == .area {
            refreshDisplays()
        } else if mode == .window {
            refreshWindows(force: true)
        }
        coordinator?.handleReselect(mode)
    }

    public func selectDisplay(_ displayID: UInt32) {
        guard !isRecording, !isStarting else { return }
        hintBanner = nil
        selectedDisplayID = displayID
    }

    public func selectWindow(_ window: PickableWindow) {
        guard !isRecording, !isStarting else { return }
        hintBanner = nil
        coordinator?.selectWindowManually(window.pickedWindow)
        persistPreferences()
    }

    public func openVisualWindowPicker() {
        guard !isRecording, !isStarting else { return }
        hintBanner = nil
        coordinator?.openVisualWindowPicker()
    }

    public func openScreenRecordingSettings() {
        permissions.openScreenRecordingSettings()
    }

    public func refreshDisplays() {
        let displays = displayProvider.availableDisplays()
        if availableDisplays != displays {
            availableDisplays = displays
        }
        if let savedID = selectedDisplayID,
           !displays.isEmpty,
           !displays.contains(where: { $0.id == savedID }) {
            selectedDisplayID = nil
        }
        coordinator?.handleDisplayParametersChanged()
    }

    public func refreshWindows(force: Bool = false) {
        let now = ContinuousClock.now
        if !force, let last = lastWindowRefreshAt, now - last < .milliseconds(350) {
            return
        }
        lastWindowRefreshAt = now

        let authorized = permissions.preflight(needsMicrophone: false) == .ready
        if isScreenRecordingAuthorized != authorized {
            isScreenRecordingAuthorized = authorized
        }
        guard authorized else {
            if !availableWindows.isEmpty {
                availableWindows = []
            }
            return
        }

        windowRefreshTask?.cancel()
        let catalog = self.windowCatalog
        windowRefreshTask = Task { [weak self] in
            let fetched = await catalog.fetchPickableWindows()
            guard !Task.isCancelled, let self else { return }
            self.applyWindowCatalog(fetched)
        }
    }

    public func refreshTargets(force: Bool = false) {
        refreshDisplays()
        refreshWindows(force: force)
    }

    /// Starts or stops lightweight background catalog polling when the toolbar is visible in Window mode.
    public func setLiveTargetMonitoringActive(_ isActive: Bool) {
        isLiveMonitoringRequested = isActive
        updateLiveMonitoring()
    }

    public func dismissHint() {
        hintBanner = nil
    }

    public func performHintAction(_ kind: CaptureHintActionKind) {
        switch kind {
        case .openScreenRecordingSettings:
            permissions.openScreenRecordingSettings()
        case .openMicrophoneSettings:
            permissions.openMicrophoneSettings()
        }
    }

    public func toggleRecording() {
        if isRecording {
            stopRecording()
        } else if !isStarting {
            beginRecordingFlow()
        }
    }

    public func closeToolbar() {
        setLiveTargetMonitoringActive(false)
        windowRefreshTask?.cancel()
        windowRefreshTask = nil
        coordinator?.dismissOverlays()
        if let session = activeSession {
            activeSession = nil
            isRecording = false
            isStarting = false
            Task {
                await session.cancelRecording()
            }
        }
        onClose()
    }

    public func dismissPickers() {
        coordinator?.dismissOverlays()
    }

    /// Resolves the concrete `CaptureTarget` for the current mode, or returns `nil`
    /// if the user must pick a window/area first.
    public func resolvedTarget() -> CaptureTarget? {
        switch sourceMode {
        case .fullScreen:
            return .display(effectiveDisplayID)
        case .window:
            guard let window = coordinator?.selectedWindow else { return nil }
            return .window(window)
        case .area:
            guard let area = coordinator?.liveAreaSelection() else { return nil }
            return .area(area)
        }
    }

    private func restorePreferences() {
        let saved = preferencesStore.load()
        isRestoring = true
        sourceMode = saved.sourceMode
        selectedDisplayID = saved.selectedDisplayID
        isMicEnabled = saved.isMicEnabled
        isSystemAudioEnabled = saved.isSystemAudioEnabled
        coordinator?.restore(window: saved.selectedWindow, area: saved.selectedArea)
        isRestoring = false
    }

    private func persistPreferences() {
        guard !isRestoring else { return }
        let snapshot = CapturePreferences(
            sourceMode: sourceMode,
            selectedDisplayID: selectedDisplayID,
            selectedWindow: coordinator?.selectedWindow,
            selectedArea: coordinator?.selectedArea,
            isMicEnabled: isMicEnabled,
            isSystemAudioEnabled: isSystemAudioEnabled
        )
        preferencesStore.save(snapshot)
    }

    private func applyWindowCatalog(_ fetched: [PickableWindow]) {
        let menuWindows = WindowMatcher.deduplicatedForMenu(fetched)
        if availableWindows != menuWindows {
            availableWindows = menuWindows
        }

        if let current = coordinator?.selectedWindow {
            let reconciled = WindowMatcher.reconcile(saved: current, against: menuWindows)
            if reconciled != current {
                coordinator?.updateSelectedWindow(reconciled)
                persistPreferences()
            }
        }
    }

    private func updateLiveMonitoring() {
        let shouldMonitor = isLiveMonitoringRequested && sourceMode == .window && !isRecording && !isStarting
        if !shouldMonitor {
            liveMonitoringTask?.cancel()
            liveMonitoringTask = nil
            return
        }

        guard liveMonitoringTask == nil else { return }
        liveMonitoringTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(2))
                } catch {
                    break
                }
                guard !Task.isCancelled, let self else { break }
                if self.coordinator?.phase == .idle {
                    self.refreshWindows(force: false)
                }
            }
        }
    }

    private func bindCoordinator() {
        coordinator?.onTargetConfirmed = { [weak self] target, shouldRecord in
            guard let self else { return }
            self.hintBanner = nil
            self.persistPreferences()
            if shouldRecord {
                self.startRecording(with: target)
            }
        }
        coordinator?.onRevertMode = { [weak self] previous in
            guard let self else { return }
            self.isRevertingMode = true
            self.sourceMode = previous
            self.isRevertingMode = false
            self.persistPreferences()
            self.updateLiveMonitoring()
        }
        coordinator?.onPermissionMissing = { [weak self] preflight in
            self?.presentPermissionHint(for: preflight)
        }
        coordinator?.onWindowCatalogUpdated = { [weak self] windows in
            self?.applyWindowCatalog(windows)
        }
    }

    private func beginRecordingFlow() {
        hintBanner = nil

        let preflight = permissions.preflight(needsMicrophone: isMicEnabled)
        if preflight != .ready {
            handleMissingPermission(preflight)
            return
        }

        if sourceMode == .area, let committed = coordinator?.commitLiveAreaSelection() {
            persistPreferences()
            startRecording(with: .area(committed))
            return
        }

        if let target = resolvedTarget() {
            startRecording(with: target)
        } else if let coordinator {
            coordinator.beginPickAndRecord(for: sourceMode)
        } else {
            let fallback = CaptureTarget.display(effectiveDisplayID)
            startRecording(with: fallback)
        }
    }

    private func handleMissingPermission(_ preflight: CapturePermissionPreflight) {
        presentPermissionHint(for: preflight)
        let permissions = self.permissions
        Task { [weak self] in
            let granted: Bool = switch preflight {
            case .missingScreenRecording:
                await permissions.requestScreenRecording()
            case .missingMicrophone:
                await permissions.requestMicrophone()
            case .ready:
                true
            }
            guard let self, granted else { return }
            self.hintBanner = nil
            self.refreshTargets(force: true)
            self.beginRecordingFlow()
        }
    }

    private func presentPermissionHint(for preflight: CapturePermissionPreflight) {
        switch preflight {
        case .ready:
            hintBanner = nil
        case .missingScreenRecording:
            hintBanner = CaptureHintBanner(
                message: "Screen Recording permission is required to capture.",
                icon: .fullscreen,
                tone: .accent,
                action: .openScreenRecordingSettings
            )
        case .missingMicrophone:
            hintBanner = CaptureHintBanner(
                message: "Microphone permission is required while mic is enabled.",
                icon: .micOff,
                tone: .accent,
                action: .openMicrophoneSettings
            )
        }
    }

    private func startRecording(with target: CaptureTarget) {
        guard !isStarting, !isRecording else { return }
        coordinator?.dismissOverlays()
        isStarting = true
        hintBanner = nil
        updateLiveMonitoring()

        let options = RecordOptionsDto(
            target: CaptureTargetResolver.resolve(target),
            systemAudio: isSystemAudioEnabled,
            micEnabled: isMicEnabled,
            micId: nil,
            cameraEnabled: false,
            cameraId: nil,
            cameraStyleJson: nil,
            fps: KairoClient.isLightMode ? 30 : 60,
            recordKeys: isKeyLoggingEnabled,
            outputDir: nil,
            projectName: nil,
            hideDesktopIcons: false,
            hideDock: false
        )

        let starter = self.recordingStarter
        Task { [weak self] in
            do {
                let session = try await starter.startRecording(options: options)
                guard let self else {
                    await session.cancelRecording()
                    return
                }
                self.activeSession = session
                self.isStarting = false
                self.isRecording = true
                self.updateLiveMonitoring()
            } catch {
                guard let self else { return }
                self.isStarting = false
                self.isRecording = false
                if case .window = target {
                    self.coordinator?.clearSelectedWindow()
                    self.persistPreferences()
                    self.refreshWindows(force: true)
                }
                self.updateLiveMonitoring()
                self.hintBanner = CaptureHintBanner(
                    message: error.localizedDescription,
                    icon: .record,
                    tone: .accent
                )
            }
        }
    }

    private func stopRecording() {
        guard let session = activeSession else {
            isRecording = false
            updateLiveMonitoring()
            return
        }
        activeSession = nil
        isRecording = false
        updateLiveMonitoring()

        Task { [weak self] in
            do {
                _ = try await session.stopRecording()
            } catch {
                guard let self else { return }
                self.hintBanner = CaptureHintBanner(
                    message: error.localizedDescription,
                    icon: .stop,
                    tone: .accent
                )
            }
        }
    }
}
