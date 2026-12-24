import SwiftUI
import XCTest
import KairoKit
import KeyboardShortcuts
@testable import KairoFeatures
@testable import KairoDesignSystem

@MainActor
final class KairoFeaturesTests: XCTestCase {
    func testToolbarVisibilityStateTransitions() {
        var events: [Bool] = []
        let state = ToolbarVisibilityState(isVisible: true)
        state.bind { visible in
            events.append(visible)
        }

        XCTAssertTrue(state.isVisible)
        XCTAssertEqual(events, [true])

        state.show()
        XCTAssertEqual(events, [true])

        state.hide()
        XCTAssertFalse(state.isVisible)
        XCTAssertEqual(events, [true, false])

        state.toggle()
        XCTAssertTrue(state.isVisible)
        XCTAssertEqual(events, [true, false, true])
    }

    func testMenuBarOptionsReflectToolbarVisibility() {
        XCTAssertEqual(MenuBarOption.toggleToolbar.title(isToolbarVisible: true), "Hide Toolbar")
        XCTAssertEqual(MenuBarOption.toggleToolbar.title(isToolbarVisible: false), "Show Toolbar")
        XCTAssertEqual(MenuBarOption.settings.title(isToolbarVisible: true), "Settings…")
        XCTAssertEqual(MenuBarOption.quit.title(isToolbarVisible: true), "Quit Kairo")
    }

    func testThemeSegmentOptionsUseRequestedIconOrderOnly() {
        let options = AppTheme.segmentOptions
        XCTAssertEqual(options.map(\.value), [.light, .dark, .system])
        XCTAssertEqual(options.map(\.icon), [.sunDim, .moonStar, .sparkles])
        XCTAssertTrue(options.allSatisfy { $0.title == nil })
    }

    func testThemeSettingsModelPersistsSelection() {
        let suiteName = "kairo.tests.theme.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Expected isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        var appliedThemes: [AppTheme] = []
        let model = ThemeSettingsModel(userDefaults: defaults) { theme in
            appliedThemes.append(theme)
        }
        XCTAssertEqual(model.selectedTheme, .system)

        model.selectedTheme = .dark
        XCTAssertEqual(appliedThemes, [.dark])

        let reloaded = ThemeSettingsModel(userDefaults: defaults) { _ in }
        XCTAssertEqual(reloaded.selectedTheme, .dark)
        XCTAssertFalse(reloaded.isTranslucent)

        reloaded.isTranslucent = true
        let reloadedTranslucent = ThemeSettingsModel(userDefaults: defaults) { _ in }
        XCTAssertTrue(reloadedTranslucent.isTranslucent)
        XCTAssertEqual(reloadedTranslucent.iconVariant, .fill)

        reloadedTranslucent.iconVariant = .solidTint
        let reloadedIconVariant = ThemeSettingsModel(userDefaults: defaults) { _ in }
        XCTAssertEqual(reloadedIconVariant.iconVariant, .solidTint)
    }

    func testAppIconStyleResolutionAndPersistence() {
        XCTAssertEqual(AppIconStyle.segmentOptions.map(\.value), [.auto, .light, .lightFlat, .dark])

        XCTAssertEqual(AppIconStyle.auto.resolvedVariant(for: .light, systemIsDark: true), .light)
        XCTAssertEqual(AppIconStyle.auto.resolvedVariant(for: .dark, systemIsDark: false), .dark)
        XCTAssertEqual(AppIconStyle.auto.resolvedVariant(for: .system, systemIsDark: false), .light)
        XCTAssertEqual(AppIconStyle.auto.resolvedVariant(for: .system, systemIsDark: true), .dark)
        XCTAssertEqual(AppIconStyle.light.resolvedVariant(for: .dark, systemIsDark: true), .light)
        XCTAssertEqual(AppIconStyle.lightFlat.resolvedVariant(for: .dark, systemIsDark: true), .lightFlat)
        XCTAssertEqual(AppIconStyle.dark.resolvedVariant(for: .light, systemIsDark: false), .dark)

        let suiteName = "kairo.tests.appicon.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Expected isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        var appliedIcons: [KairoAppIconVariant] = []
        var systemDark = false
        let model = ThemeSettingsModel(
            userDefaults: defaults,
            applyAppearance: { _ in },
            applyAppIcon: { appliedIcons.append($0) },
            resolveSystemIsDark: { systemDark }
        )

        XCTAssertEqual(model.appIconStyle, .auto)
        model.applyTheme()
        XCTAssertEqual(appliedIcons, [.light])

        systemDark = true
        model.applyAppIcon()
        XCTAssertEqual(appliedIcons, [.light, .dark])

        model.selectedTheme = .light
        XCTAssertEqual(appliedIcons, [.light, .dark, .light])

        model.appIconStyle = .lightFlat
        XCTAssertEqual(appliedIcons, [.light, .dark, .light, .lightFlat])

        let reloaded = ThemeSettingsModel(
            userDefaults: defaults,
            applyAppearance: { _ in },
            applyAppIcon: { _ in }
        )
        XCTAssertEqual(reloaded.appIconStyle, .lightFlat)
        XCTAssertEqual(reloaded.resolvedAppIconVariant, .lightFlat)
    }

    func testProjectSwitcherMenuLabelFormatting() {
        let named = ProjectSummaryDto(
            path: "/tmp/Demo.kairo",
            name: "Product Demo",
            modifiedEpochMs: 1_700_000_000_000,
            durationMs: 65_000
        )
        XCTAssertEqual(EditorProjectSwitcherView.menuLabel(for: named), "Product Demo (1m 5s)")

        let unnamed = ProjectSummaryDto(
            path: "/tmp/FallbackRecording.kairo",
            name: "   ",
            modifiedEpochMs: 1_700_000_000_000,
            durationMs: 12_000
        )
        XCTAssertEqual(EditorProjectSwitcherView.menuLabel(for: unnamed), "FallbackRecording (12.0s)")
    }

    func testCommandCatalogCompletenessAndUniqueness() {
        let commands = KairoCommandCatalog.all
        XCTAssertEqual(commands.count, KairoCommandID.allCases.count)
        XCTAssertEqual(Set(commands.map(\.id)), Set(KairoCommandID.allCases))

        for command in commands {
            XCTAssertFalse(command.title.isEmpty, "Expected non-empty title for \(command.id.rawValue)")
            XCTAssertFalse(command.subtitle.isEmpty, "Expected non-empty subtitle for \(command.id.rawValue)")
            XCTAssertFalse(command.keywords.isEmpty, "Expected search keywords for \(command.id.rawValue)")
        }
    }

    func testNoDefaultShortcutCollisionsWithinScope() {
        var seenByScope: [KairoCommandScope: Set<KeyboardShortcuts.Shortcut>] = [:]
        var globalShortcuts: Set<KeyboardShortcuts.Shortcut> = []

        for command in KairoCommandCatalog.all {
            guard let shortcut = command.shortcutName?.defaultShortcut else { continue }
            if command.scope == .global {
                XCTAssertTrue(
                    globalShortcuts.insert(shortcut).inserted,
                    "Duplicate global default shortcut on \(command.id.rawValue)"
                )
            } else {
                XCTAssertFalse(
                    globalShortcuts.contains(shortcut),
                    "Scoped command \(command.id.rawValue) collides with global shortcut"
                )
                var scopeSet = seenByScope[command.scope, default: []]
                XCTAssertTrue(
                    scopeSet.insert(shortcut).inserted,
                    "Duplicate default shortcut in scope \(command.scope) on \(command.id.rawValue)"
                )
                seenByScope[command.scope] = scopeSet
            }
        }
    }

    func testCommandRegistrySearchAndRecordingIsolation() {
        let settingsMatches = KairoCommandRegistry.search(query: "preferences")
        XCTAssertTrue(settingsMatches.contains { $0.id == .windowOpenSettings })

        let privacyMatches = KairoCommandRegistry.search(query: "privacy")
        XCTAssertTrue(privacyMatches.contains { $0.id == .timelineAddMask })

        let cursorTabMatches = KairoCommandRegistry.search(query: "cursor", category: .inspector)
        XCTAssertEqual(cursorTabMatches.map(\.id), [.inspectorCursor])

        // Ensure Recording Toolbar items live in their own isolated catalog, not in Command Bar search.
        let catalogIdentifiers = Set(KairoCommandCatalog.all.map(\.commandIdentifier))
        let recordingIdentifiers = Set(RecordingToolbarCatalog.all.map(\.commandIdentifier))
        XCTAssertTrue(catalogIdentifiers.isDisjoint(with: recordingIdentifiers))
        XCTAssertEqual(RecordingToolbarCatalog.all.count, RecordingToolbarCommandID.allCases.count)
        XCTAssertEqual(Set(RecordingToolbarCatalog.all.map(\.id)), Set(RecordingToolbarCommandID.allCases))
    }

    func testCommandDispatcherRoutesAppAndLibraryActions() {
        let dispatcher = KairoCommandDispatcher()
        var events: [String] = []

        dispatcher.registerAppTarget(
            KairoAppCommandTarget(
                toggleToolbar: { events.append("toggleToolbar") },
                openLibrary: { events.append("openLibrary") },
                openRecording: { events.append("openRecording") },
                openSettings: { events.append("openSettings") },
                checkForUpdates: { events.append("checkForUpdates") },
                quit: { events.append("quit") }
            )
        )

        XCTAssertTrue(dispatcher.dispatch(.appToggleToolbar))
        XCTAssertTrue(dispatcher.dispatch(.windowOpenLibrary))
        XCTAssertTrue(dispatcher.dispatch(.windowOpenRecording))
        XCTAssertTrue(dispatcher.dispatch(.windowOpenSettings))
        XCTAssertTrue(dispatcher.dispatch(.appCheckForUpdates))
        XCTAssertTrue(dispatcher.dispatch(.appQuit))
        XCTAssertTrue(dispatcher.dispatch(.libraryNewRecording, onNewRecording: { events.append("newRecording") }))
        XCTAssertFalse(dispatcher.dispatch(.editorUndo, editorModel: nil))

        XCTAssertEqual(
            events,
            ["toggleToolbar", "openLibrary", "openRecording", "openSettings", "checkForUpdates", "quit", "newRecording"]
        )
    }

    func testLayoutResolvedDefaultShortcutsAndMigration() {
        let settingsCmd = KairoCommandCatalog.command(for: .windowOpenSettings)
        XCTAssertEqual(settingsCmd.shortcutName?.defaultShortcut?.displayString, "⌘,")
        XCTAssertEqual(settingsCmd.shortcutName?.defaultShortcut?.swiftUIKeyEquivalent, KeyEquivalent(","))

        let undoCmd = KairoCommandCatalog.command(for: .editorUndo)
        XCTAssertEqual(undoCmd.shortcutName?.defaultShortcut?.displayString, "⌘Z")
        XCTAssertEqual(undoCmd.shortcutName?.defaultShortcut?.swiftUIKeyEquivalent, KeyEquivalent("z"))

        let quitCmd = KairoCommandCatalog.command(for: .appQuit)
        XCTAssertEqual(quitCmd.shortcutName?.defaultShortcut?.displayString, "⌘Q")
        XCTAssertEqual(quitCmd.shortcutName?.defaultShortcut?.swiftUIKeyEquivalent, KeyEquivalent("q"))

        let suiteName = "kairo.tests.shortcuts.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Expected isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        KairoShortcuts.migrateLegacyANSIDefaultsIfNeeded(userDefaults: defaults)
        XCTAssertEqual(defaults.integer(forKey: "kairo.shortcuts.layoutDefaultsVersion"), 2)
    }

    func testCommandBarShortcutAndFeaturedDefaults() {
        let commandBar = KairoCommandCatalog.command(for: .editorCommandBar)
        XCTAssertEqual(commandBar.scope, .editor)
        XCTAssertEqual(commandBar.shortcutName?.defaultShortcut?.displayString, "⌘K")
        XCTAssertEqual(commandBar.shortcutName?.defaultShortcut?.swiftUIKeyEquivalent, KeyEquivalent("k"))

        let featured = KairoCommandCatalog.featuredCommands()
        XCTAssertFalse(featured.isEmpty)
        XCTAssertTrue(featured.contains { $0.id == .timelineAddZoom })
        XCTAssertTrue(featured.contains { $0.id == .timelineSplitAtPlayhead })
        XCTAssertTrue(featured.contains { $0.id == .editorExport })
        XCTAssertFalse(featured.contains { $0.id == .editorCommandBar })
    }

    func testUpdateSettingsModelReflectsDriverStateAndSyncsPreferences() {
        let driver = MockUpdateDriver(
            isConfigured: true,
            canCheckForUpdates: false,
            automaticallyChecksForUpdates: true,
            automaticallyDownloadsUpdates: false,
            lastUpdateCheckDate: nil
        )
        let model = UpdateSettingsModel(driver: driver)

        XCTAssertTrue(model.isConfigured)
        XCTAssertFalse(model.canCheckForUpdates)
        XCTAssertTrue(model.automaticallyChecksForUpdates)
        XCTAssertFalse(model.automaticallyDownloadsUpdates)
        XCTAssertNil(model.lastUpdateCheckDate)

        model.startIfConfigured()
        XCTAssertEqual(driver.startCount, 1)
        XCTAssertTrue(model.canCheckForUpdates)

        model.automaticallyChecksForUpdates = false
        model.automaticallyDownloadsUpdates = true
        XCTAssertEqual(driver.autoCheckWriteCount, 1)
        XCTAssertEqual(driver.autoDownloadWriteCount, 1)
        XCTAssertFalse(driver.automaticallyChecksForUpdates)
        XCTAssertTrue(driver.automaticallyDownloadsUpdates)

        let checkedDate = Date(timeIntervalSince1970: 1_750_000_000)
        driver.simulateExternalStateChange(
            canCheckForUpdates: false,
            automaticallyChecksForUpdates: true,
            automaticallyDownloadsUpdates: false,
            lastUpdateCheckDate: checkedDate
        )

        XCTAssertFalse(model.canCheckForUpdates)
        XCTAssertTrue(model.automaticallyChecksForUpdates)
        XCTAssertFalse(model.automaticallyDownloadsUpdates)
        XCTAssertEqual(model.lastUpdateCheckDate, checkedDate)
        XCTAssertEqual(driver.autoCheckWriteCount, 1)
        XCTAssertEqual(driver.autoDownloadWriteCount, 1)

        model.checkForUpdates()
        XCTAssertEqual(driver.checkForUpdatesCount, 1)
    }

    func testSparkleUpdateDriverRejectsMissingConfiguration() {
        XCTAssertFalse(SparkleUpdateDriver.hasRequiredConfiguration(in: .main))

        let driver = SparkleUpdateDriver(bundle: .main)
        driver.startIfConfigured()
        XCTAssertFalse(driver.isConfigured)
        XCTAssertFalse(driver.canCheckForUpdates)
    }

    func testOnboardingManagerPersistenceAndFinalSupportSlide() {
        let suiteName = "kairo.tests.onboarding.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Expected isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let themeModel = ThemeSettingsModel(
            userDefaults: defaults,
            applyAppearance: { _ in },
            applyAppIcon: { _ in }
        )
        let manager = OnboardingManager(themeModel: themeModel, userDefaults: defaults)

        XCTAssertFalse(manager.hasCompletedTour)
        manager.markTourCompleted()
        XCTAssertTrue(manager.hasCompletedTour)

        let reloaded = OnboardingManager(themeModel: themeModel, userDefaults: defaults)
        XCTAssertTrue(reloaded.hasCompletedTour)

        reloaded.resetOnboarding()
        XCTAssertFalse(reloaded.hasCompletedTour)

        let pages = OnboardingManager.makePages()
        XCTAssertGreaterThanOrEqual(pages.count, 4)
        XCTAssertEqual(pages.first?.prefersAppIconFallback, true)

        guard let lastPage = pages.last else {
            XCTFail("Expected non-empty tour pages")
            return
        }
        XCTAssertEqual(lastPage.id, "support")
        let actionURLs = Set(lastPage.actions.compactMap(\.url))
        if let supportURL = SettingsAboutTabView.supportURL {
            XCTAssertTrue(actionURLs.contains(supportURL))
        } else {
            XCTFail("Expected SettingsAboutTabView.supportURL to be non-nil")
        }
        if let issuesURL = SettingsAboutTabView.issuesURL {
            XCTAssertTrue(actionURLs.contains(issuesURL))
        } else {
            XCTFail("Expected SettingsAboutTabView.issuesURL to be non-nil")
        }

        let recordAction = TourPageAction(
            id: "screen-recording-permission",
            title: OnboardingCopy.allowScreenRecordingButtonTitle,
            icon: .monitor,
            variant: .secondary
        )
        let pagesWithPermission = OnboardingManager.makePages(recordActions: [recordAction])
        let recordPage = pagesWithPermission.first { $0.id == "record" }
        XCTAssertEqual(recordPage?.actions.map(\.id), ["screen-recording-permission"])
        XCTAssertEqual(pagesWithPermission.last?.id, "support")
    }

    func testOnboardingPermissionsModelFlow() async {
        let permissions = MockOnboardingPermissions(isGranted: false, requestResult: false)
        let model = OnboardingPermissionsModel(permissions: permissions)

        let initialAction = model.screenRecordingAction()
        XCTAssertEqual(initialAction.title, OnboardingCopy.allowScreenRecordingButtonTitle)
        XCTAssertEqual(initialAction.icon, .monitor)
        XCTAssertEqual(initialAction.variant, .secondary)
        XCTAssertFalse(initialAction.isDisabled)

        await model.performScreenRecordingAction()
        XCTAssertEqual(permissions.requestCount, 1)
        XCTAssertEqual(permissions.openSettingsCount, 0)
        XCTAssertTrue(model.hasRequestedScreenRecording)
        XCTAssertFalse(model.isScreenRecordingGranted)

        let settingsAction = model.screenRecordingAction()
        XCTAssertEqual(settingsAction.title, OnboardingCopy.openScreenRecordingSettingsButtonTitle)
        XCTAssertEqual(settingsAction.icon, .externalLink)
        XCTAssertEqual(settingsAction.variant, .secondary)
        XCTAssertFalse(settingsAction.isDisabled)

        await model.performScreenRecordingAction()
        XCTAssertEqual(permissions.requestCount, 1)
        XCTAssertEqual(permissions.openSettingsCount, 1)

        permissions.isGranted = true
        model.refresh()
        XCTAssertTrue(model.isScreenRecordingGranted)
        XCTAssertFalse(model.hasRequestedScreenRecording)

        let grantedAction = model.screenRecordingAction()
        XCTAssertEqual(grantedAction.title, OnboardingCopy.screenRecordingGrantedButtonTitle)
        XCTAssertEqual(grantedAction.icon, .check)
        XCTAssertEqual(grantedAction.variant, .secondary)
        XCTAssertTrue(grantedAction.isDisabled)
    }
}

private final class MockOnboardingPermissions: CapturePermissionChecking, @unchecked Sendable {
    var isGranted: Bool
    var requestResult: Bool
    private(set) var requestCount = 0
    private(set) var openSettingsCount = 0

    init(isGranted: Bool, requestResult: Bool) {
        self.isGranted = isGranted
        self.requestResult = requestResult
    }

    func preflight(needsMicrophone: Bool) -> CapturePermissionPreflight {
        isGranted ? .ready : .missingScreenRecording
    }

    func requestScreenRecording() async -> Bool {
        requestCount += 1
        if requestResult {
            isGranted = true
        }
        return requestResult
    }

    func requestMicrophone() async -> Bool { false }

    @MainActor
    func openScreenRecordingSettings() {
        openSettingsCount += 1
    }

    @MainActor
    func openMicrophoneSettings() {}
}

@MainActor
private final class MockUpdateDriver: KairoUpdateDriver {
    var isConfigured: Bool
    var canCheckForUpdates: Bool
    var lastUpdateCheckDate: Date?
    var onStateChange: (() -> Void)?

    private var _automaticallyChecksForUpdates: Bool
    var automaticallyChecksForUpdates: Bool {
        get { _automaticallyChecksForUpdates }
        set {
            autoCheckWriteCount += 1
            _automaticallyChecksForUpdates = newValue
        }
    }

    private var _automaticallyDownloadsUpdates: Bool
    var automaticallyDownloadsUpdates: Bool {
        get { _automaticallyDownloadsUpdates }
        set {
            autoDownloadWriteCount += 1
            _automaticallyDownloadsUpdates = newValue
        }
    }

    var startCount = 0
    var checkForUpdatesCount = 0
    var autoCheckWriteCount = 0
    var autoDownloadWriteCount = 0

    init(
        isConfigured: Bool,
        canCheckForUpdates: Bool,
        automaticallyChecksForUpdates: Bool,
        automaticallyDownloadsUpdates: Bool,
        lastUpdateCheckDate: Date?
    ) {
        self.isConfigured = isConfigured
        self.canCheckForUpdates = canCheckForUpdates
        self._automaticallyChecksForUpdates = automaticallyChecksForUpdates
        self._automaticallyDownloadsUpdates = automaticallyDownloadsUpdates
        self.lastUpdateCheckDate = lastUpdateCheckDate
    }

    func startIfConfigured() {
        startCount += 1
        if isConfigured {
            canCheckForUpdates = true
        }
        onStateChange?()
    }

    func checkForUpdates() {
        checkForUpdatesCount += 1
    }

    func simulateExternalStateChange(
        canCheckForUpdates: Bool,
        automaticallyChecksForUpdates: Bool,
        automaticallyDownloadsUpdates: Bool,
        lastUpdateCheckDate: Date?
    ) {
        self.canCheckForUpdates = canCheckForUpdates
        self._automaticallyChecksForUpdates = automaticallyChecksForUpdates
        self._automaticallyDownloadsUpdates = automaticallyDownloadsUpdates
        self.lastUpdateCheckDate = lastUpdateCheckDate
        onStateChange?()
    }
}
