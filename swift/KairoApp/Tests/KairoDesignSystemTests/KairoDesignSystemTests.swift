import SwiftUI
import XCTest
@testable import KairoDesignSystem

final class KairoDesignSystemTests: XCTestCase {
    @MainActor
    func testAllKubaiIconsLoadAsTemplateImages() {
        XCTAssertFalse(KairoIcon.allCases.isEmpty)
        for icon in KairoIcon.allCases.prefix(50) {
            let image = KairoIconCache.shared.image(for: icon)
            XCTAssertNotNil(image, "Expected native Kubai image for \(icon.rawValue)")
            XCTAssertTrue(image?.isTemplate == true, "Expected template tinting on \(icon.rawValue)")
        }
        for icon in [KairoIcon.video, .record, .repeat] {
            let image = KairoIconCache.shared.image(for: icon)
            XCTAssertNotNil(image)
            let hasOpaquePixels = image?.cgImage(forProposedRect: nil, context: nil, hints: nil).map { cgImage -> Bool in
                guard let data = cgImage.dataProvider?.data as Data? else { return false }
                return data.contains { $0 != 0 }
            } ?? false
            XCTAssertTrue(hasOpaquePixels, "Expected non-empty rendered strokes for \(icon.rawValue)")
        }
    }

    @MainActor
    func testKairoIconViewRendersAllLineVariantsWithForegroundStyle() {
        for variant in KubaiLineVariant.allCases {
            let view = KairoIconView(.folderOpen, size: 24)
                .foregroundStyle(Color.red)
                .kairoIconVariant(variant)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2.0
            let cgImage = renderer.cgImage
            XCTAssertNotNil(cgImage, "Expected rendered CGImage for variant \(variant.rawValue)")
            let hasNonZeroPixels = cgImage.flatMap { image -> Bool? in
                guard let data = image.dataProvider?.data as Data? else { return false }
                return data.contains { $0 != 0 }
            } ?? false
            XCTAssertTrue(hasNonZeroPixels, "Expected visible pixels for variant \(variant.rawValue)")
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
