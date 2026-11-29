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

    func testTokenSanity() {
        XCTAssertGreaterThan(RadiusTokens.control, 0)
        XCTAssertGreaterThan(SizeTokens.controlHeight, SizeTokens.controlHeightCompact)
        XCTAssertGreaterThan(SizeTokens.iconMd, SizeTokens.iconSm)
        XCTAssertGreaterThan(SpacingTokens.controlHorizontal, SpacingTokens.iconGap)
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
