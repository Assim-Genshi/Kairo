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
    /// Optional pre-recording countdown duration in seconds (0 = start immediately; ready for future 3-2-1 UI).
    public var countdownSeconds: Int = 0
    /// Unified toolbar recording phase shared across all toolbar controls.
    public private(set) var phase: RecordingToolbarPhase = .idle
    public var hintBanner: CaptureHintBanner?

    public private(set) var availableDisplays: [DisplayOption] = []
    public private(set) var availableWindows: [PickableWindow] = []
    public private(set) var isScreenRecordingAuthorized = false

    @ObservationIgnored private var activeSession: (any CaptureRecordingSession)?
    @ObservationIgnored private var recordingGeneration: UInt64 = 0
    @ObservationIgnored private var isRevertingMode = false
    @ObservationIgnored private var isRestoring = false
    @ObservationIgnored private var isLiveMonitoringRequested = false
    @ObservationIgnored private var windowRefreshTask: Task<Void, Never>?
    @ObservationIgnored private var liveMonitoringTask: Task<Void, Never>?
    @ObservationIgnored private var recordingTask: Task<Void, Never>?
    @ObservationIgnored private var clockTask: Task<Void, Never>?
    @ObservationIgnored private var lastWindowRefreshAt: ContinuousClock.Instant?

    @ObservationIgnored private let permissions: any CapturePermissionChecking
    @ObservationIgnored private let displayProvider: any DisplayProviding
    @ObservationIgnored private let windowCatalog: any WindowCataloging
    @ObservationIgnored private let preferencesStore: any CapturePreferencesStoring
    @ObservationIgnored private let recordingStarter: any CaptureRecordingStarting
    @ObservationIgnored private let coordinator: CaptureSelectionCoordinator?
    @ObservationIgnored private let countdownTickInterval: Duration
    @ObservationIgnored private let clockPollInterval: Duration
    @ObservationIgnored private let onClose: () -> Void
    @ObservationIgnored private let onRecordingFinished: ((String) -> Void)?

    public init(
        permissions: any CapturePermissionChecking = CapturePermissionService(),
        displayProvider: (any DisplayProviding)? = nil,
        windowCatalog: any WindowCataloging = WindowCatalogService(),
        preferencesStore: (any CapturePreferencesStoring)? = nil,
        recordingStarter: any CaptureRecordingStarting = KairoRecordingStarter(),
        coordinator: CaptureSelectionCoordinator? = nil,
        countdownTickInterval: Duration = .seconds(1),
        clockPollInterval: Duration = .milliseconds(100),
        deferInitialPreflight: Bool = false,
        onRecordingFinished: ((String) -> Void)? = nil,
        onClose: @escaping () -> Void
    ) {
        self.permissions = permissions
        self.displayProvider = displayProvider ?? DisplayService()
        self.windowCatalog = windowCatalog
        self.preferencesStore = preferencesStore ?? CapturePreferencesStore()
        self.recordingStarter = recordingStarter
        self.coordinator = coordinator
        self.countdownTickInterval = countdownTickInterval
        self.clockPollInterval = clockPollInterval
        self.onRecordingFinished = onRecordingFinished
        self.onClose = onClose
        restorePreferences()
        bindCoordinator()
        refreshDisplays()
        if !deferInitialPreflight {
            isScreenRecordingAuthorized = permissions.preflight(needsMicrophone: false) == .ready
        }
    }

    public var isRecording: Bool {
        phase.isRecording
    }

    public var isPaused: Bool {
        phase.isPaused
    }

    public var isStarting: Bool {
        phase.isStarting
    }

    public var isRecordingActive: Bool {
        phase.showsRecordingControls
    }

    public var timerText: String {
        RecordingClockFormatter.label(for: phase)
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
        guard phase.isIdle else { return }
        hintBanner = nil
        if mode == .fullScreen || mode == .area {
            refreshDisplays()
        } else if mode == .window {
            refreshWindows(force: true)
        }
        coordinator?.handleReselect(mode)
    }

    public func selectDisplay(_ displayID: UInt32) {
        guard phase.isIdle else { return }
        hintBanner = nil
        selectedDisplayID = displayID
    }

    public func selectWindow(_ window: PickableWindow) {
        guard phase.isIdle else { return }
        hintBanner = nil
        coordinator?.selectWindowManually(window.pickedWindow)
        persistPreferences()
    }

    public func openVisualWindowPicker() {
        guard phase.isIdle else { return }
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
        switch phase {
        case .idle:
            beginRecordingFlow()
        case .countdown:
            cancelActiveRecording()
        case .starting:
            break
        case .recording, .paused:
            stopRecording()
        }
    }

    public func togglePause() {
        setPaused(!phase.isPaused)
    }

    public func setPaused(_ wantsPaused: Bool) {
        guard let session = activeSession,
              phase.canTogglePause,
              wantsPaused != phase.isPaused
        else {
            return
        }

        let actualPaused = session.togglePause()
        let elapsed = max(phase.elapsedSeconds, session.elapsedSeconds())
        if actualPaused {
            clockTask?.cancel()
            clockTask = nil
            phase = .paused(elapsedSeconds: elapsed)
        } else {
            phase = .recording(elapsedSeconds: elapsed)
            startClockPolling(for: session, generation: recordingGeneration)
        }
    }

    public func closeToolbar() {
        setLiveTargetMonitoringActive(false)
        windowRefreshTask?.cancel()
        windowRefreshTask = nil
        coordinator?.dismissOverlays()
        cancelActiveRecording()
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
        let shouldMonitor = isLiveMonitoringRequested && sourceMode == .window && phase.isIdle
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
        guard phase.isIdle else { return }
        coordinator?.dismissOverlays()
        hintBanner = nil

        recordingGeneration &+= 1
        let generation = recordingGeneration
        let countdownTotal = max(0, countdownSeconds)

        if countdownTotal > 0 {
            phase = .countdown(secondsRemaining: countdownTotal)
            updateLiveMonitoring()
            let tickInterval = self.countdownTickInterval
            recordingTask = Task { [weak self] in
                for remaining in stride(from: countdownTotal, through: 1, by: -1) {
                    guard !Task.isCancelled, let self, self.recordingGeneration == generation else { return }
                    self.phase = .countdown(secondsRemaining: remaining)
                    do {
                        try await Task.sleep(for: tickInterval)
                    } catch {
                        return
                    }
                }
                guard !Task.isCancelled, let self, self.recordingGeneration == generation else { return }
                await self.launchCaptureSession(with: target, generation: generation)
            }
        } else {
            phase = .starting
            updateLiveMonitoring()
            recordingTask = Task { [weak self] in
                guard let self else { return }
                await self.launchCaptureSession(with: target, generation: generation)
            }
        }
    }

    private func launchCaptureSession(with target: CaptureTarget, generation: UInt64) async {
        guard recordingGeneration == generation else { return }
        phase = .starting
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

        do {
            let session = try await recordingStarter.startRecording(options: options)
            guard !Task.isCancelled, recordingGeneration == generation else {
                await session.cancelRecording()
                return
            }
            activeSession = session
            phase = .recording(elapsedSeconds: max(0, session.elapsedSeconds()))
            updateLiveMonitoring()
            startClockPolling(for: session, generation: generation)
        } catch {
            guard !Task.isCancelled, recordingGeneration == generation else { return }
            phase = .idle
            if case .window = target {
                coordinator?.clearSelectedWindow()
                persistPreferences()
                refreshWindows(force: true)
            }
            updateLiveMonitoring()
            hintBanner = CaptureHintBanner(
                message: error.localizedDescription,
                icon: .record,
                tone: .accent
            )
        }
    }

    private func startClockPolling(for session: any CaptureRecordingSession, generation: UInt64) {
        clockTask?.cancel()
        let pollInterval = self.clockPollInterval
        clockTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: pollInterval)
                } catch {
                    break
                }
                guard !Task.isCancelled, let self, self.recordingGeneration == generation, self.phase.isRecording else {
                    break
                }
                let nextElapsed = max(0, session.elapsedSeconds())
                if Int(nextElapsed.rounded(.down)) != Int(self.phase.elapsedSeconds.rounded(.down)) {
                    self.phase = .recording(elapsedSeconds: nextElapsed)
                }
            }
        }
    }

    private func stopRecording() {
        recordingGeneration &+= 1
        recordingTask?.cancel()
        recordingTask = nil
        clockTask?.cancel()
        clockTask = nil

        guard let session = activeSession else {
            phase = .idle
            updateLiveMonitoring()
            return
        }
        activeSession = nil
        phase = .idle
        updateLiveMonitoring()

        Task { [weak self] in
            do {
                let savedPath = try await session.stopRecording()
                guard let self else { return }
                self.onRecordingFinished?(savedPath)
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

    private func cancelActiveRecording() {
        recordingGeneration &+= 1
        recordingTask?.cancel()
        recordingTask = nil
        clockTask?.cancel()
        clockTask = nil

        let session = activeSession
        activeSession = nil
        phase = .idle
        updateLiveMonitoring()

        if let session {
            Task {
                await session.cancelRecording()
            }
        }
    }
}
