import CoreGraphics
import Foundation
import XCTest
@testable import KairoFeatures
@testable import KairoDesignSystem
import KairoKit

@MainActor
final class CaptureTargetsTests: XCTestCase {
    func testWindowHitTesterSelectsFrontmostWindowOnMatchingDisplay() {
        let back = PickableWindow(
            id: 1,
            app: "Safari",
            title: "Docs",
            displayID: 10,
            rect: CGRect(x: 0, y: 0, width: 1000, height: 800),
            zOrder: 5
        )
        let front = PickableWindow(
            id: 2,
            app: "Xcode",
            title: "Kairo",
            displayID: 10,
            rect: CGRect(x: 100, y: 100, width: 400, height: 300),
            zOrder: 1
        )
        let otherDisplay = PickableWindow(
            id: 3,
            app: "Notes",
            title: "",
            displayID: 20,
            rect: CGRect(x: 100, y: 100, width: 400, height: 300),
            zOrder: 0
        )

        let windows = [back, front, otherDisplay]
        XCTAssertEqual(WindowHitTester.window(at: CGPoint(x: 200, y: 200), onDisplay: 10, in: windows)?.id, 2)
        XCTAssertEqual(WindowHitTester.window(at: CGPoint(x: 800, y: 600), onDisplay: 10, in: windows)?.id, 1)
        XCTAssertEqual(WindowHitTester.window(at: CGPoint(x: 200, y: 200), onDisplay: 20, in: windows)?.id, 3)
        XCTAssertNil(WindowHitTester.window(at: CGPoint(x: 1200, y: 850), onDisplay: 10, in: windows))
    }

    func testAreaSelectionModelDrawMoveResizeClampAndDiscardTiny() {
        let model = AreaSelectionModel()
        let bounds = CGSize(width: 1440, height: 900)

        // Draw new selection
        model.beginDrag(at: CGPoint(x: 100, y: 120), onDisplay: 1, in: bounds)
        model.updateDrag(to: CGPoint(x: 500, y: 420), onDisplay: 1, in: bounds)
        model.endDrag()
        XCTAssertEqual(model.confirmedSelection(), AreaSelection(displayID: 1, rect: CGRect(x: 100, y: 120, width: 400, height: 300)))

        // Move inside bounds (clamped at right/bottom edge)
        model.beginDrag(at: CGPoint(x: 200, y: 200), onDisplay: 1, in: bounds)
        model.updateDrag(to: CGPoint(x: 1400, y: 880), onDisplay: 1, in: bounds)
        model.endDrag()
        XCTAssertEqual(model.confirmedSelection()?.rect, CGRect(x: 1040, y: 600, width: 400, height: 300))

        // Resize from top-left corner
        model.beginDrag(at: CGPoint(x: 1042, y: 602), onDisplay: 1, in: bounds)
        model.updateDrag(to: CGPoint(x: 840, y: 500), onDisplay: 1, in: bounds)
        model.endDrag()
        XCTAssertEqual(model.confirmedSelection()?.rect, CGRect(x: 840, y: 500, width: 600, height: 400))

        // Dragging on another display moves active selection there; tiny rect discarded
        model.beginDrag(at: CGPoint(x: 50, y: 50), onDisplay: 2, in: bounds)
        model.updateDrag(to: CGPoint(x: 55, y: 55), onDisplay: 2, in: bounds)
        model.endDrag()
        XCTAssertNil(model.confirmedSelection())
    }

    func testAreaSelectionModelRemapsAndClampsSavedAreaWhenDisplayDisconnected() {
        let builtIn = DisplayOption(id: 1, name: "Built-in", widthPoints: 1440, heightPoints: 900, isMain: true)
        let savedOnDisconnected = AreaSelection(
            displayID: 99,
            rect: CGRect(x: 1200, y: 700, width: 600, height: 400)
        )

        let model = AreaSelectionModel(
            initialSelection: savedOnDisconnected,
            recordAfterConfirm: false,
            availableDisplays: [builtIn],
            fallbackDisplayID: 1
        )

        XCTAssertEqual(model.activeDisplayID, 1)
        XCTAssertEqual(model.rect(on: 1), CGRect(x: 840, y: 500, width: 600, height: 400))
        XCTAssertEqual(model.confirmedSelection(), AreaSelection(displayID: 1, rect: CGRect(x: 840, y: 500, width: 600, height: 400)))
    }

    func testCaptureTargetResolverMapsAllTargets() {
        let displayTarget = CaptureTargetResolver.resolve(.display(42))
        if case .display(let id) = displayTarget {
            XCTAssertEqual(id, 42)
        } else {
            XCTFail("Expected display target")
        }

        let window = PickedWindow(id: 77, app: "Terminal", title: "zsh", displayID: 42)
        if case .window(let id) = CaptureTargetResolver.resolve(.window(window)) {
            XCTAssertEqual(id, 77)
        } else {
            XCTFail("Expected window target")
        }

        let area = AreaSelection(displayID: 42, rect: CGRect(x: 10, y: 20, width: 640, height: 360))
        if case .area(let displayId, let x, let y, let width, let height) = CaptureTargetResolver.resolve(.area(area)) {
            XCTAssertEqual(displayId, 42)
            XCTAssertEqual(x, 10)
            XCTAssertEqual(y, 20)
            XCTAssertEqual(width, 640)
            XCTAssertEqual(height, 360)
        } else {
            XCTFail("Expected area target")
        }
    }

    func testSelectionCoordinatorOpensPickerAndRevertsOnCancelWithoutTarget() {
        let presenter = MockOverlayPresenter()
        let permissions = MockPermissionChecker(preflightResult: .ready)
        let coordinator = CaptureSelectionCoordinator(
            catalog: MockWindowCatalog(windows: []),
            permissions: permissions,
            presenter: presenter
        )

        var revertedTo: CaptureSourceMode?
        coordinator.onRevertMode = { revertedTo = $0 }

        coordinator.handleModeChange(from: .fullScreen, to: .window)
        XCTAssertEqual(coordinator.phase, .pickingWindow(recordAfter: false))
        XCTAssertEqual(presenter.windowShowCount, 1)

        // Switching to Area while Window picker is open reuses flow and keeps original previous mode
        coordinator.handleModeChange(from: .window, to: .area)
        XCTAssertEqual(coordinator.phase, .pickingArea(recordAfter: false))
        XCTAssertEqual(presenter.areaShowCount, 1)

        // Cancel with no saved area reverts back to .fullScreen
        coordinator.cancelSelection()
        XCTAssertEqual(coordinator.phase, .idle)
        XCTAssertEqual(revertedTo, .fullScreen)
    }

    func testSelectionCoordinatorPreservesTargetAndSupportsReselectAndRecordAfter() {
        let presenter = MockOverlayPresenter()
        let coordinator = CaptureSelectionCoordinator(
            catalog: MockWindowCatalog(windows: []),
            permissions: MockPermissionChecker(preflightResult: .ready),
            presenter: presenter
        )

        var confirmed: (CaptureTarget, Bool)?
        coordinator.onTargetConfirmed = { confirmed = ($0, $1) }

        coordinator.beginPickAndRecord(for: .window)
        XCTAssertEqual(coordinator.phase, .pickingWindow(recordAfter: true))

        let picked = PickedWindow(id: 99, app: "Finder", title: "Home", displayID: 1)
        coordinator.completeWindowSelection(picked)
        XCTAssertEqual(coordinator.phase, .idle)
        XCTAssertEqual(coordinator.selectedWindow, picked)
        XCTAssertEqual(confirmed?.0, .window(picked))
        XCTAssertEqual(confirmed?.1, true)

        // Re-select opens window picker again without auto-recording
        coordinator.handleReselect(.window)
        XCTAssertEqual(coordinator.phase, .pickingWindow(recordAfter: false))
        XCTAssertEqual(presenter.windowShowCount, 2)
        coordinator.dismissOverlays()
    }

    func testSwitchingBackToAreaAlwaysShowsSavedSelectionAndCommitsLiveEdits() {
        let presenter = MockOverlayPresenter()
        let display = DisplayOption(id: 1, name: "Main", widthPoints: 1440, heightPoints: 900, isMain: true)
        let coordinator = CaptureSelectionCoordinator(
            catalog: MockWindowCatalog(windows: []),
            permissions: MockPermissionChecker(preflightResult: .ready),
            presenter: presenter,
            displayProvider: MockDisplayProvider(currentID: 1, mainID: 1, displays: [display])
        )

        let saved = AreaSelection(displayID: 1, rect: CGRect(x: 100, y: 120, width: 500, height: 320))
        coordinator.handleModeChange(from: .fullScreen, to: .area)
        coordinator.completeAreaSelection(saved)
        XCTAssertEqual(coordinator.selectedArea, saved)
        XCTAssertEqual(presenter.areaShowCount, 1)

        // Leave Area mode, then return — overlay MUST reappear pre-populated with saved area.
        coordinator.handleModeChange(from: .area, to: .fullScreen)
        coordinator.handleModeChange(from: .fullScreen, to: .area)
        XCTAssertEqual(coordinator.phase, .pickingArea(recordAfter: false))
        XCTAssertEqual(presenter.areaShowCount, 2)
        XCTAssertEqual(presenter.lastAreaModel?.confirmedSelection(), saved)

        // Adjusting live in the overlay and committing updates selectedArea directly.
        let bounds = CGSize(width: 1440, height: 900)
        presenter.lastAreaModel?.beginDrag(at: CGPoint(x: 40, y: 40), onDisplay: 1, in: bounds)
        presenter.lastAreaModel?.updateDrag(to: CGPoint(x: 340, y: 240), onDisplay: 1, in: bounds)
        presenter.lastAreaModel?.endDrag()

        let expectedLive = AreaSelection(displayID: 1, rect: CGRect(x: 40, y: 40, width: 300, height: 200))
        XCTAssertEqual(coordinator.liveAreaSelection(), expectedLive)
        XCTAssertEqual(coordinator.commitLiveAreaSelection(), expectedLive)
        XCTAssertEqual(coordinator.selectedArea, expectedLive)
        coordinator.dismissOverlays()
    }

    func testCapturePreferencesStoreRoundTripsToUserDefaults() {
        let suiteName = "kairo.tests.capture-prefs.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Expected isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = CapturePreferencesStore(userDefaults: defaults)
        XCTAssertEqual(store.load(), CapturePreferences())

        let expected = CapturePreferences(
            sourceMode: .window,
            selectedDisplayID: 42,
            selectedWindow: PickedWindow(id: 77, app: "Xcode", title: "Kairo", displayID: 42),
            selectedArea: AreaSelection(displayID: 42, rect: CGRect(x: 50, y: 60, width: 640, height: 360)),
            isMicEnabled: true,
            isSystemAudioEnabled: false
        )
        store.save(expected)
        XCTAssertEqual(store.load(), expected)
    }

    func testWindowMatcherReconcilesAndDeduplicatesMultiDisplayWindows() {
        let safariLeft = PickableWindow(
            id: 10,
            app: "Safari",
            title: "GitHub",
            displayID: 1,
            rect: CGRect(x: 0, y: 0, width: 200, height: 400),
            zOrder: 2
        )
        let safariRight = PickableWindow(
            id: 10,
            app: "Safari",
            title: "GitHub",
            displayID: 2,
            rect: CGRect(x: 0, y: 0, width: 800, height: 600),
            zOrder: 2
        )
        let terminal = PickableWindow(
            id: 20,
            app: "Terminal",
            title: "zsh",
            displayID: 1,
            rect: CGRect(x: 10, y: 10, width: 500, height: 400),
            zOrder: 0
        )
        let notes = PickableWindow(
            id: 30,
            app: "Notes",
            title: "Roadmap",
            displayID: 1,
            rect: CGRect(x: 20, y: 20, width: 400, height: 300),
            zOrder: 1
        )

        let deduplicated = WindowMatcher.deduplicatedForMenu([safariLeft, safariRight, terminal, notes])
        XCTAssertEqual(deduplicated.map(\.id), [20, 30, 10])
        XCTAssertEqual(deduplicated.last?.displayID, 2)

        // Exact ID match updates changed title & displayID
        let byID = WindowMatcher.reconcile(
            saved: PickedWindow(id: 10, app: "Safari", title: "Old Tab", displayID: 1),
            against: [safariLeft, safariRight, terminal]
        )
        XCTAssertEqual(byID, PickedWindow(id: 10, app: "Safari", title: "GitHub", displayID: 2))

        // Exact app + title fallback when window ID changed after relaunch
        let byTitle = WindowMatcher.reconcile(
            saved: PickedWindow(id: 999, app: "Notes", title: "Roadmap", displayID: 1),
            against: [terminal, notes]
        )
        XCTAssertEqual(byTitle, PickedWindow(id: 30, app: "Notes", title: "Roadmap", displayID: 1))

        // Same-app frontmost fallback when both ID and title changed
        let byApp = WindowMatcher.reconcile(
            saved: PickedWindow(id: 888, app: "Terminal", title: "old-session", displayID: 1),
            against: [terminal, notes]
        )
        XCTAssertEqual(byApp, PickedWindow(id: 20, app: "Terminal", title: "zsh", displayID: 1))

        // Closed app returns nil
        let gone = WindowMatcher.reconcile(
            saved: PickedWindow(id: 777, app: "Slack", title: "General", displayID: 1),
            against: [terminal, notes]
        )
        XCTAssertNil(gone)
    }

    func testWindowPickerLiveRefreshDetectsNewWindows() async {
        let first = PickableWindow(id: 1, app: "Finder", title: "Home", displayID: 1, rect: CGRect(x: 0, y: 0, width: 400, height: 300), zOrder: 0)
        let second = PickableWindow(id: 2, app: "Safari", title: "New Tab", displayID: 1, rect: CGRect(x: 50, y: 50, width: 600, height: 400), zOrder: 0)
        let catalog = SequenceWindowCatalog(responses: [[first], [second, first]])
        let model = WindowPickerModel(catalog: catalog)

        model.startLiveRefresh(interval: .milliseconds(30))
        try? await Task.sleep(for: .milliseconds(120))
        model.cancelLoad()

        XCTAssertFalse(model.isLoading)
        XCTAssertEqual(model.windows.map(\.id), [2, 1])
    }

    func testToolbarModelUsesDynamicDisplayAndBlocksMissingPermissions() {
        let displayProvider = MockDisplayProvider(
            currentID: 777,
            mainID: 1,
            displays: [
                DisplayOption(id: 777, name: "Built-in", widthPoints: 1440, heightPoints: 900, isMain: true),
                DisplayOption(id: 888, name: "Studio Display", widthPoints: 2560, heightPoints: 1440, isMain: false)
            ]
        )
        let permissions = MockPermissionChecker(preflightResult: .missingScreenRecording)
        let starter = MockRecordingStarter()

        let model = RecordingToolbarModel(
            permissions: permissions,
            displayProvider: displayProvider,
            windowCatalog: MockWindowCatalog(windows: []),
            preferencesStore: InMemoryPreferencesStore(),
            recordingStarter: starter,
            onClose: {}
        )

        XCTAssertFalse(model.isKeyLoggingEnabled)
        XCTAssertEqual(model.resolvedTarget(), .display(777))
        XCTAssertEqual(model.activeDisplayLabel, "Built-in")

        model.selectDisplay(888)
        XCTAssertEqual(model.resolvedTarget(), .display(888))
        XCTAssertEqual(model.activeDisplayLabel, "Studio Display")

        model.toggleRecording()
        XCTAssertEqual(model.hintBanner?.action, .openScreenRecordingSettings)
        XCTAssertFalse(model.isRecording)
    }

    func testToolbarModelPersistsSelectionsAndReconcilesAcrossReload() async {
        let store = InMemoryPreferencesStore()
        let mainDisplay = DisplayOption(id: 1, name: "Built-in", widthPoints: 1440, heightPoints: 900, isMain: true)
        let extDisplay = DisplayOption(id: 2, name: "Studio Display", widthPoints: 2560, heightPoints: 1440, isMain: false)
        let initialWindow = PickableWindow(id: 50, app: "Safari", title: "Kairo", displayID: 1, rect: CGRect(x: 0, y: 0, width: 800, height: 600), zOrder: 0)

        let displayProvider = MutableDisplayProvider(currentID: 1, mainID: 1, displays: [mainDisplay, extDisplay])
        let permissions = MockPermissionChecker(preflightResult: .ready)
        let presenter = MockOverlayPresenter()
        let coordinator = CaptureSelectionCoordinator(
            catalog: MockWindowCatalog(windows: [initialWindow]),
            permissions: permissions,
            presenter: presenter,
            displayProvider: displayProvider
        )

        let firstModel = RecordingToolbarModel(
            permissions: permissions,
            displayProvider: displayProvider,
            windowCatalog: MockWindowCatalog(windows: [initialWindow]),
            preferencesStore: store,
            recordingStarter: MockRecordingStarter(),
            coordinator: coordinator,
            onClose: {}
        )

        firstModel.selectDisplay(2)
        firstModel.isMicEnabled = true
        firstModel.isSystemAudioEnabled = false
        firstModel.sourceMode = .window
        firstModel.selectWindow(initialWindow)

        // Simulate app relaunch: Safari got a new CGWindowID (500) and Studio Display was unplugged.
        displayProvider.displays = [mainDisplay]
        let relaunchedWindow = PickableWindow(id: 500, app: "Safari", title: "Kairo", displayID: 1, rect: CGRect(x: 0, y: 0, width: 800, height: 600), zOrder: 0)
        let secondCoordinator = CaptureSelectionCoordinator(
            catalog: MockWindowCatalog(windows: [relaunchedWindow]),
            permissions: permissions,
            presenter: MockOverlayPresenter(),
            displayProvider: displayProvider
        )
        let secondModel = RecordingToolbarModel(
            permissions: permissions,
            displayProvider: displayProvider,
            windowCatalog: MockWindowCatalog(windows: [relaunchedWindow]),
            preferencesStore: store,
            recordingStarter: MockRecordingStarter(),
            coordinator: secondCoordinator,
            onClose: {}
        )

        XCTAssertEqual(secondModel.sourceMode, .window)
        XCTAssertTrue(secondModel.isMicEnabled)
        XCTAssertFalse(secondModel.isSystemAudioEnabled)
        XCTAssertNil(secondModel.selectedDisplayID)
        XCTAssertEqual(secondModel.effectiveDisplayID, 1)

        secondModel.refreshWindows(force: true)
        try? await Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(secondModel.activeWindowTarget?.id, 500)
        XCTAssertEqual(secondModel.activeWindowLabel, "Safari — Kairo")
    }

    func testAreaActionBarPlacesBelowOrCentersInsideWhenNearBottom() {
        let bounds = CGSize(width: 1440, height: 900)
        let barHeight = LayoutTokens.Controls.compactHeight
        let offset = LayoutTokens.Picker.actionBarOffset

        let upper = CGRect(x: 200, y: 100, width: 400, height: 300)
        let belowPos = AreaSelectionActionBar.position(for: upper, in: bounds)
        XCTAssertEqual(belowPos.x, 400)
        XCTAssertEqual(belowPos.y, upper.maxY + offset + (barHeight / 2))

        let bottom = CGRect(x: 200, y: 600, width: 400, height: 300)
        let centerPos = AreaSelectionActionBar.position(for: bottom, in: bounds)
        XCTAssertEqual(centerPos.x, 400)
        XCTAssertEqual(centerPos.y, bottom.midY)

        let thinBottom = CGRect(x: 200, y: 880, width: 400, height: 20)
        let clampedPos = AreaSelectionActionBar.position(for: thinBottom, in: bounds)
        XCTAssertEqual(clampedPos.y, bounds.height - (barHeight / 2) - offset)
    }
}

private struct MockWindowCatalog: WindowCataloging {
    let windows: [PickableWindow]
    func fetchPickableWindows() async -> [PickableWindow] { windows }
}

private actor SequenceWindowCatalog: WindowCataloging {
    private let responses: [[PickableWindow]]
    private var index = 0

    init(responses: [[PickableWindow]]) {
        self.responses = responses
    }

    func fetchPickableWindows() async -> [PickableWindow] {
        guard !responses.isEmpty else { return [] }
        let current = responses[min(index, responses.count - 1)]
        index += 1
        return current
    }
}

private struct MockPermissionChecker: CapturePermissionChecking {
    let preflightResult: CapturePermissionPreflight
    func preflight(needsMicrophone: Bool) -> CapturePermissionPreflight { preflightResult }
    func requestScreenRecording() async -> Bool { false }
    func requestMicrophone() async -> Bool { false }
    @MainActor func openScreenRecordingSettings() {}
    @MainActor func openMicrophoneSettings() {}
}

@MainActor
private final class MockOverlayPresenter: PickerOverlayPresenting {
    var windowShowCount = 0
    var areaShowCount = 0
    var dismissCount = 0
    var lastAreaModel: AreaSelectionModel?

    func showWindowPicker(
        model: WindowPickerModel,
        onSelect: @escaping (PickedWindow) -> Void,
        onCancel: @escaping () -> Void
    ) {
        windowShowCount += 1
    }

    func showAreaPicker(
        model: AreaSelectionModel,
        onConfirm: @escaping (AreaSelection) -> Void,
        onCancel: @escaping () -> Void
    ) {
        areaShowCount += 1
        lastAreaModel = model
    }

    func dismissOverlays() {
        dismissCount += 1
    }
}

@MainActor
private struct MockDisplayProvider: DisplayProviding {
    let currentID: UInt32
    let mainID: UInt32
    var displays: [DisplayOption] = []

    func currentDisplayID() -> UInt32 { currentID }
    func mainDisplayID() -> UInt32 { mainID }
    func availableDisplays() -> [DisplayOption] { displays }
}

@MainActor
private final class MutableDisplayProvider: DisplayProviding {
    var currentID: UInt32
    var mainID: UInt32
    var displays: [DisplayOption]

    init(currentID: UInt32, mainID: UInt32, displays: [DisplayOption]) {
        self.currentID = currentID
        self.mainID = mainID
        self.displays = displays
    }

    func currentDisplayID() -> UInt32 { currentID }
    func mainDisplayID() -> UInt32 { mainID }
    func availableDisplays() -> [DisplayOption] { displays }
}

@MainActor
private final class InMemoryPreferencesStore: CapturePreferencesStoring {
    var stored = CapturePreferences()
    func load() -> CapturePreferences { stored }
    func save(_ preferences: CapturePreferences) { stored = preferences }
}

private final class MockRecordingStarter: CaptureRecordingStarting, @unchecked Sendable {
    var startedOptions: [RecordOptionsDto] = []
    func startRecording(options: RecordOptionsDto) async throws -> any CaptureRecordingSession {
        startedOptions.append(options)
        return MockRecordingSession()
    }
}

private final class MockRecordingSession: CaptureRecordingSession {
    func stopRecording() async throws -> String { "/tmp/test.glide" }
    func cancelRecording() async {}
}
