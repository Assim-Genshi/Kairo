import KeyboardShortcuts
import SwiftUI
import XCTest
@testable import KairoDesignSystem

final class KairoDesignSystemTests: XCTestCase {
    @MainActor
    func testAllKairoIconsHaveBakedTemplateAssets() {
        XCTAssertFalse(KairoIcon.allCases.isEmpty)
        for icon in KairoIcon.allCases {
            for variant in KairoIconVariant.allCases {
                let image = KairoIconCache.shared.image(for: icon, variant: variant)
                XCTAssertNotNil(
                    image,
                    "Missing baked icon asset for '\(icon.rawValue)' (\(variant.rawValue)). Run ./scripts/sync-icons.sh."
                )
                XCTAssertTrue(
                    image?.isTemplate == true,
                    "Expected template tinting on '\(icon.rawValue)' (\(variant.rawValue))"
                )
                let hasOpaquePixels = image?.cgImage(forProposedRect: nil, context: nil, hints: nil).map { cgImage -> Bool in
                    guard let data = cgImage.dataProvider?.data as Data? else { return false }
                    return data.contains { $0 != 0 }
                } ?? false
                XCTAssertTrue(
                    hasOpaquePixels,
                    "Expected non-empty rendered pixels for '\(icon.rawValue)' (\(variant.rawValue))"
                )
            }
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

    @MainActor
    func testTrafficLightTokensAndTitleBarAlignment() {
        XCTAssertEqual(LayoutTokens.Editor.titleBarHeight, LayoutTokens.TrafficLights.bandHeight)
        XCTAssertEqual(LayoutTokens.TrafficLights.centerY, LayoutTokens.TrafficLights.bandHeight / 2)
        XCTAssertEqual(LayoutTokens.TrafficLights.clearance(isFullScreen: false), LayoutTokens.TrafficLights.clearance)
        XCTAssertEqual(LayoutTokens.TrafficLights.clearance(isFullScreen: true), 0)
        XCTAssertEqual(Lights.centre.x, LayoutTokens.TrafficLights.centerX)
        XCTAssertEqual(Lights.centre.y, LayoutTokens.TrafficLights.centerY)
        XCTAssertTrue((5...6).contains(LayoutTokens.Editor.recentProjectsMenuLimit))
        XCTAssertGreaterThan(LayoutTokens.CanvasBackground.dotSpacing, LayoutTokens.CanvasBackground.dotSize)
        XCTAssertGreaterThan(LayoutTokens.CanvasBackground.dotSize, 0)
    }

    @MainActor
    func testKeyboardShortcutConversionAndFormatting() {
        let cmdS = KeyboardShortcuts.Shortcut(.s, modifiers: .command)
        XCTAssertEqual(cmdS.swiftUIKeyEquivalent, KeyEquivalent("s"))
        XCTAssertEqual(cmdS.swiftUIModifiers, .command)
        XCTAssertEqual(cmdS.displayString, "⌘S")
        XCTAssertEqual(cmdS.keyTokens, ["⌘", "S"])

        let shiftCmdE = KeyboardShortcuts.Shortcut(.e, modifiers: [.command, .shift])
        XCTAssertEqual(shiftCmdE.swiftUIKeyEquivalent, KeyEquivalent("e"))
        XCTAssertEqual(shiftCmdE.swiftUIModifiers, [.command, .shift])
        XCTAssertEqual(shiftCmdE.displayString, "⇧⌘E")
        XCTAssertEqual(shiftCmdE.keyTokens, ["⇧", "⌘", "E"])

        // Layout-independent consistency check for keys that vary across QWERTY/AZERTY.
        let cmdZ = KeyboardShortcuts.Shortcut.forCharacter("z", modifiers: .command)
        XCTAssertNotNil(cmdZ)
        XCTAssertEqual(cmdZ?.swiftUIKeyEquivalent, KeyEquivalent("z"))
        XCTAssertEqual(cmdZ?.displayString, "⌘Z")
        XCTAssertEqual(cmdZ?.keyTokens, ["⌘", "Z"])

        let cmdComma = KeyboardShortcuts.Shortcut.forCharacter(",", modifiers: .command)
        XCTAssertNotNil(cmdComma)
        XCTAssertEqual(cmdComma?.swiftUIKeyEquivalent, KeyEquivalent(","))
        XCTAssertEqual(cmdComma?.displayString, "⌘,")
        XCTAssertEqual(cmdComma?.keyTokens, ["⌘", ","])

        let space = KeyboardShortcuts.Shortcut(.space, modifiers: [])
        XCTAssertEqual(space.swiftUIKeyEquivalent, .space)
        XCTAssertEqual(space.swiftUIModifiers, [])
        XCTAssertEqual(space.keyTokens, ["Space"])

        let leftArrow = KeyboardShortcuts.Shortcut(.leftArrow, modifiers: [])
        XCTAssertEqual(leftArrow.swiftUIKeyEquivalent, .leftArrow)
        XCTAssertEqual(leftArrow.keyTokens, ["←"])

        let escape = KeyboardShortcuts.Shortcut(.escape, modifiers: [])
        XCTAssertEqual(escape.swiftUIKeyEquivalent, .escape)
        XCTAssertEqual(escape.keyTokens, ["Esc"])
    }

    @MainActor
    func testCommandDescriptorPresentationAndTooltip() {
        let testShortcutName = KeyboardShortcuts.Name(
            "test.descriptor.\(UUID().uuidString)",
            default: .init(.p, modifiers: .command)
        )
        defer { KeyboardShortcuts.setShortcut(nil, for: testShortcutName) }

        struct StubCommand: KairoCommandDescriptor {
            let commandIdentifier = "test.play"
            let title = "Play"
            let alternateTitle: String? = "Pause"
            let subtitle = "Toggle playback"
            let icon: KairoIcon = .play
            let alternateIcon: KairoIcon? = .pause
            let shortcutName: KeyboardShortcuts.Name?
        }

        let command = StubCommand(shortcutName: testShortcutName)
        let inactive = command.presentation(isActive: false)
        XCTAssertEqual(inactive.title, "Play")
        XCTAssertEqual(inactive.icon, .play)
        XCTAssertEqual(inactive.shortcutDisplay, "⌘P")
        XCTAssertEqual(inactive.tooltipText, "Toggle playback (⌘P)")

        let active = command.presentation(isActive: true)
        XCTAssertEqual(active.title, "Pause")
        XCTAssertEqual(active.icon, .pause)
        XCTAssertEqual(active.tooltipText, "Toggle playback (⌘P)")
    }

    @MainActor
    func testBrandLogoSVGAndAppIconVariantsLoad() {
        let logo = KairoBrandAssets.statusBarLogoImage()
        XCTAssertNotNil(logo, "Expected kairo-logo.svg to load from KairoDesignSystem resources")
        XCTAssertEqual(logo?.isTemplate, true)
        XCTAssertEqual(logo?.size, NSSize(width: LayoutTokens.MenuBar.iconSize, height: LayoutTokens.MenuBar.iconSize))

        if let cgImage = logo?.cgImage(forProposedRect: nil, context: nil, hints: nil),
           let data = cgImage.dataProvider?.data as Data?
        {
            let hasOpaque = data.contains { $0 != 0 }
            let hasTransparent = data.contains { $0 == 0 }
            XCTAssertTrue(hasOpaque, "Expected kairo-logo.svg to render visible foreground pixels")
            XCTAssertTrue(hasTransparent, "Expected kairo-logo.svg to preserve transparent background/cutout")
        } else {
            XCTFail("Expected rasterizable CGImage from statusBarLogoImage")
        }

        for variant in KairoAppIconVariant.allCases {
            let icon = KairoBrandAssets.appIconImage(for: variant)
            XCTAssertNotNil(icon, "Expected bundled .icns for \(variant.rawValue)")
            XCTAssertGreaterThan(icon?.representations.count ?? 0, 0)
        }
    }

    @MainActor
    func testShortcutRenderCacheMatchesLibraryOutputAndIsStable() {
        let shortcuts: [KeyboardShortcuts.Shortcut] = [
            .init(.z, modifiers: .command),
            .init(.z, modifiers: [.command, .shift]),
            .init(.space),
            .init(.leftArrow),
            .init(.escape),
        ]

        for shortcut in shortcuts {
            // First call fills the cache, second call must return the identical memoized value.
            let first = shortcut.displayString
            let second = shortcut.displayString
            XCTAssertEqual(first, second)
            XCTAssertEqual(first, shortcut.description)
            XCTAssertEqual(
                KairoShortcutRenderCache.entry(for: shortcut).menuKeyEquivalent,
                shortcut.nsMenuItemKeyEquivalent
            )
        }
    }

    @MainActor
    func testCommandBarShellRendersWhileContentIsLoading() {
        let view = KairoCommandBarView(
            query: .constant(""),
            items: [],
            isLoading: true,
            placeholderRowCount: 10,
            sectionTitle: "Suggested",
            onSelect: { _ in },
            onDismiss: {}
        )

        let renderer = ImageRenderer(content: view)
        renderer.scale = 2.0
        XCTAssertNotNil(renderer.cgImage, "Expected the Command Bar shell to render before items load")
    }

    @MainActor
    func testCommandBarRendersInLightAndDarkAppearances() {
        let items: [KairoCommandBarItem] = [
            KairoCommandBarItem(
                id: "timeline.add-zoom",
                title: "Zoom",
                subtitle: "Add zoom at playhead",
                categoryTitle: "Timeline",
                icon: .zoomIn
            ),
            KairoCommandBarItem(
                id: "editor.export",
                title: "Export",
                subtitle: "Export video or GIF",
                categoryTitle: "Editor",
                icon: .download,
                shortcutDisplay: "⌘E"
            ),
        ]

        for scheme in [ColorScheme.light, .dark] {
            for candidateItems in [items, []] {
                let view = KairoCommandBarView(
                    query: .constant(candidateItems.isEmpty ? "zzz" : ""),
                    items: candidateItems,
                    sectionTitle: candidateItems.isEmpty ? nil : "Suggested",
                    onSelect: { _ in },
                    onDismiss: {}
                )
                .preferredColorScheme(scheme)

                let renderer = ImageRenderer(content: view)
                renderer.scale = 2.0
                let cgImage = renderer.cgImage
                XCTAssertNotNil(cgImage, "Expected rendered CGImage for KairoCommandBarView in \(scheme)")
                let hasVisiblePixels = cgImage.flatMap { image -> Bool? in
                    guard let data = image.dataProvider?.data as Data? else { return false }
                    return data.contains { $0 != 0 }
                } ?? false
                XCTAssertTrue(hasVisiblePixels)
            }
        }
    }

    @MainActor
    func testTourSlideshowRendersInLightAndDarkAppearances() {
        XCTAssertNil(KairoBrandAssets.showcaseImage(named: "nonexistent-showcase-image", isDark: false))
        XCTAssertNil(KairoBrandAssets.showcaseImage(named: "nonexistent-showcase-image", isDark: true))

        let pages = [
            TourPage(
                id: "welcome",
                imageName: "tour-welcome",
                fallbackIcon: .sparkles,
                prefersAppIconFallback: true,
                title: "Welcome to Kairo",
                description: "Record and edit smooth product demos natively on macOS."
            ),
            TourPage(
                id: "record",
                imageName: "tour-record",
                fallbackIcon: .record,
                title: "Capture Any Screen, Window, or Area",
                description: "Grant screen recording permission to start capturing.",
                actions: [
                    TourPageAction(
                        id: "screen-recording-permission",
                        title: "Screen Recording Allowed",
                        icon: .check,
                        variant: .secondary,
                        isDisabled: true
                    ),
                ]
            ),
            TourPage(
                id: "support",
                imageName: "tour-support",
                fallbackIcon: .heart,
                title: "Help Shape Kairo",
                description: "Support development or report issues on GitHub.",
                actions: [
                    TourPageAction(id: "support", title: "Support Kairo", icon: .heart, variant: .secondary),
                    TourPageAction(id: "issue", title: "Report an Issue", icon: .externalLink, variant: .secondary),
                ]
            ),
        ]

        for scheme in [ColorScheme.light, .dark] {
            let buttonRow = HStack(spacing: SpacingTokens.sm) {
                KairoButton("Back", icon: .chevronLeft, iconPlacement: .leading, variant: .secondary) {}
                KairoButton("Continue", icon: .chevronRight, iconPlacement: .trailing, variant: .primary) {}
            }
            let buttonRenderer = ImageRenderer(content: buttonRow.preferredColorScheme(scheme))
            buttonRenderer.scale = 2.0
            XCTAssertNotNil(buttonRenderer.cgImage, "Expected rendered CGImage for KairoButton placements in \(scheme)")

            let view = TourSlideshowView(
                pages: pages,
                onFinish: {},
                onClose: {}
            )
            .preferredColorScheme(scheme)

            let renderer = ImageRenderer(content: view)
            renderer.scale = 2.0
            let cgImage = renderer.cgImage
            XCTAssertNotNil(cgImage, "Expected rendered CGImage for TourSlideshowView in \(scheme)")
            let hasVisiblePixels = cgImage.flatMap { image -> Bool? in
                guard let data = image.dataProvider?.data as Data? else { return false }
                return data.contains { $0 != 0 }
            } ?? false
            XCTAssertTrue(hasVisiblePixels)
        }
    }
}
