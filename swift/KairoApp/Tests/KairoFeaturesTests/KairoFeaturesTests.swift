import XCTest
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
}
