import XCTest
@testable import KairoDesignSystem

final class KairoDesignSystemTests: XCTestCase {
    func testAllKubaiIconsLoadAsTemplateImages() {
        XCTAssertFalse(KairoIcon.allCases.isEmpty)
        for icon in KairoIcon.allCases {
            let image = KairoIconCache.shared.image(for: icon)
            XCTAssertNotNil(image, "Expected bundled Kubai SVG for \(icon.rawValue)")
            XCTAssertTrue(image?.isTemplate == true, "Expected template tinting on \(icon.rawValue)")
        }
    }

    func testConcentricRadiusMathAndHairlineBorder() {
        XCTAssertEqual(BorderTokens.hairlineBorder, 0.5)
        XCTAssertEqual(
            LayoutTokens.SegmentedTabs.itemRadius,
            LayoutTokens.SegmentedTabs.containerRadius - LayoutTokens.SegmentedTabs.containerInset
        )
        XCTAssertEqual(
            RadiusTokens.controlContainerItem,
            RadiusTokens.controlContainer - SpacingTokens.Control.containerInset
        )
        XCTAssertEqual(
            RadiusTokens.toolbar,
            RadiusTokens.control + SpacingTokens.Control.toolbarPadding
        )
        XCTAssertEqual(AnimationTokens.fast, 0.15)
        XCTAssertEqual(AnimationTokens.defaultColorTransitionDuration, 0.30)
        XCTAssertEqual(AnimationTokens.tabSelectionDuration, 0.30)
        XCTAssertEqual(
            LayoutTokens.Controls.embeddedItemHeight(for: LayoutTokens.Controls.regularHeight),
            LayoutTokens.Controls.regularHeight - (SpacingTokens.Control.containerInset * 2)
        )
        XCTAssertEqual(LayoutTokens.Handle.columns * LayoutTokens.Handle.rows, 6)
        XCTAssertGreaterThan(LayoutTokens.Controls.regularHeight, LayoutTokens.Controls.compactHeight)
        XCTAssertEqual(TranslucentStyleTokens.tintValue, 0.5)
    }

    func testSegmentOptionsExposeStableIdentityAndLabels() {
        let labeled = KairoSegmentOption(value: "display", title: "Display", icon: .fullscreen)
        XCTAssertEqual(labeled.id, "display")
        XCTAssertEqual(labeled.accessibilityLabel, "Display")

        let iconOnly = KairoSegmentOption(value: "area", icon: .crop, accessibilityLabel: "Selected Area")
        XCTAssertNil(iconOnly.title)
        XCTAssertEqual(iconOnly.accessibilityLabel, "Selected Area")
    }
}
