import Foundation
import Observation

/// State machine coordinating Full Screen / Window / Area target picking and overlay lifecycles.
@Observable
@MainActor
public final class CaptureSelectionCoordinator {
    public private(set) var phase: CapturePickerPhase = .idle
    public private(set) var selectedWindow: PickedWindow?
    public private(set) var selectedArea: AreaSelection?

    private var modeBeforePicking: CaptureSourceMode = .fullScreen
    private var activeWindowModel: WindowPickerModel?
    private var activeAreaModel: AreaSelectionModel?

    private let catalog: any WindowCataloging
    private let permissions: any CapturePermissionChecking
    private let presenter: any PickerOverlayPresenting
    private let displayProvider: (any DisplayProviding)?

    public var onTargetConfirmed: ((CaptureTarget, Bool) -> Void)?
    public var onRevertMode: ((CaptureSourceMode) -> Void)?
    public var onPermissionMissing: ((CapturePermissionPreflight) -> Void)?
    public var onWindowCatalogUpdated: (([PickableWindow]) -> Void)?

    public init(
        catalog: any WindowCataloging,
        permissions: any CapturePermissionChecking,
        presenter: any PickerOverlayPresenting,
        displayProvider: (any DisplayProviding)? = nil
    ) {
        self.catalog = catalog
        self.permissions = permissions
        self.presenter = presenter
        self.displayProvider = displayProvider
    }

    /// Seeds previously persisted window and area selections without presenting overlays.
    public func restore(window: PickedWindow?, area: AreaSelection?) {
        selectedWindow = window
        selectedArea = area
    }

    public func handleModeChange(from oldMode: CaptureSourceMode, to newMode: CaptureSourceMode) {
        switch newMode {
        case .fullScreen:
            dismissOverlays()
        case .window:
            if !phase.isActive {
                modeBeforePicking = oldMode
            }
            if selectedWindow == nil || phase.isActive {
                openWindowPicker(recordAfter: false)
            }
        case .area:
            if !phase.isActive {
                modeBeforePicking = oldMode
            }
            // Always show the Area overlay when entering Area mode so saved selections
            // are immediately visible and ready to adjust or confirm.
            openAreaPicker(recordAfter: false)
        }
    }

    public func handleReselect(_ mode: CaptureSourceMode) {
        switch mode {
        case .fullScreen:
            dismissOverlays()
        case .window:
            modeBeforePicking = .window
            openWindowPicker(recordAfter: false)
        case .area:
            modeBeforePicking = .area
            openAreaPicker(recordAfter: false)
        }
    }

    public func beginPickAndRecord(for mode: CaptureSourceMode) {
        switch mode {
        case .fullScreen:
            break
        case .window:
            modeBeforePicking = .window
            openWindowPicker(recordAfter: true)
        case .area:
            modeBeforePicking = .area
            openAreaPicker(recordAfter: true)
        }
    }

    /// Opens the visual window picker on demand (e.g. from the manual window menu).
    public func openVisualWindowPicker() {
        modeBeforePicking = .window
        openWindowPicker(recordAfter: false)
    }

    /// Selects a window explicitly from the manual window selector menu.
    public func selectWindowManually(_ window: PickedWindow) {
        selectedWindow = window
        dismissOverlays()
        onTargetConfirmed?(.window(window), false)
    }

    /// Updates the stored window after background catalog reconciliation without firing selection side effects.
    public func updateSelectedWindow(_ window: PickedWindow?) {
        selectedWindow = window
    }

    public func completeWindowSelection(_ window: PickedWindow) {
        let shouldRecord = switch phase {
        case .pickingWindow(let recordAfter): recordAfter
        default: false
        }
        selectedWindow = window
        dismissOverlays()
        onTargetConfirmed?(.window(window), shouldRecord)
    }

    public func completeAreaSelection(_ area: AreaSelection) {
        let shouldRecord = switch phase {
        case .pickingArea(let recordAfter): recordAfter
        default: false
        }
        selectedArea = area
        dismissOverlays()
        onTargetConfirmed?(.area(area), shouldRecord)
    }

    /// Returns the live area selection (preferring any open overlay's current rectangle)
    /// normalized against connected displays without mutating stored state.
    public func liveAreaSelection() -> AreaSelection? {
        if let live = activeAreaModel?.confirmedSelection() {
            return live
        }
        guard let saved = selectedArea else { return nil }
        guard let displayProvider else { return saved }
        return AreaSelectionModel.normalized(
            saved,
            availableDisplays: displayProvider.availableDisplays(),
            fallbackDisplayID: displayProvider.currentDisplayID()
        )
    }

    /// Commits any live area overlay selection (or normalized saved area) into `selectedArea`.
    @discardableResult
    public func commitLiveAreaSelection() -> AreaSelection? {
        guard let resolved = liveAreaSelection() else { return nil }
        selectedArea = resolved
        return resolved
    }

    public func handleDisplayParametersChanged() {
        guard let displayProvider else { return }
        let displays = displayProvider.availableDisplays()
        let fallbackID = displayProvider.currentDisplayID()
        activeAreaModel?.reconcileDisplays(displays, fallbackDisplayID: fallbackID)
        if let saved = selectedArea {
            selectedArea = AreaSelectionModel.normalized(
                saved,
                availableDisplays: displays,
                fallbackDisplayID: fallbackID
            )
        }
    }

    public func cancelSelection() {
        let cancelledPhase = phase
        dismissOverlays()
        switch cancelledPhase {
        case .pickingWindow where selectedWindow == nil:
            onRevertMode?(modeBeforePicking)
        case .pickingArea where selectedArea == nil:
            onRevertMode?(modeBeforePicking)
        default:
            break
        }
    }

    public func dismissOverlays() {
        activeWindowModel?.cancelLoad()
        activeWindowModel = nil
        activeAreaModel = nil
        phase = .idle
        presenter.dismissOverlays()
    }

    public func clearSelectedWindow() {
        selectedWindow = nil
    }

    private func openWindowPicker(recordAfter: Bool) {
        let preflight = permissions.preflight(needsMicrophone: false)
        if preflight != .ready {
            dismissOverlays()
            onPermissionMissing?(preflight)
            if selectedWindow == nil {
                onRevertMode?(modeBeforePicking)
            }
            return
        }
        activeAreaModel = nil
        phase = .pickingWindow(recordAfter: recordAfter)
        let model = WindowPickerModel(catalog: catalog)
        model.onWindowsUpdated = { [weak self] windows in
            self?.onWindowCatalogUpdated?(windows)
        }
        activeWindowModel = model
        presenter.showWindowPicker(
            model: model,
            onSelect: { [weak self] window in
                self?.completeWindowSelection(window)
            },
            onCancel: { [weak self] in
                self?.cancelSelection()
            }
        )
        model.startLiveRefresh()
    }

    private func openAreaPicker(recordAfter: Bool) {
        let preflight = permissions.preflight(needsMicrophone: false)
        if preflight != .ready {
            dismissOverlays()
            onPermissionMissing?(preflight)
            if selectedArea == nil {
                onRevertMode?(modeBeforePicking)
            }
            return
        }
        activeWindowModel?.cancelLoad()
        activeWindowModel = nil
        phase = .pickingArea(recordAfter: recordAfter)
        let displays = displayProvider?.availableDisplays() ?? []
        let fallbackDisplayID = displayProvider?.currentDisplayID()
        let model = AreaSelectionModel(
            initialSelection: selectedArea,
            recordAfterConfirm: recordAfter,
            availableDisplays: displays,
            fallbackDisplayID: fallbackDisplayID
        )
        activeAreaModel = model
        presenter.showAreaPicker(
            model: model,
            onConfirm: { [weak self] area in
                self?.completeAreaSelection(area)
            },
            onCancel: { [weak self] in
                self?.cancelSelection()
            }
        )
    }
}
