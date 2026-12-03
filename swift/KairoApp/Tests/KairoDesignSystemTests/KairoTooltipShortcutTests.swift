import AppKit
import CoreGraphics
import Foundation
import KeyboardShortcuts
import SwiftUI
import XCTest
@testable import KairoDesignSystem

final class KairoTooltipShortcutTests: XCTestCase {
    // MARK: - Parser

    func testParserSplitsModifiersAndSymbols() {
        XCTAssertEqual(KairoShortcutParser.keys(from: "⌘["), ["⌘", "["])
        XCTAssertEqual(KairoShortcutParser.keys(from: "⌘⇧P"), ["⌘", "⇧", "P"])
    }

    func testParserKeepsNamedKeysTogether() {
        XCTAssertEqual(KairoShortcutParser.keys(from: "Esc"), ["Esc"])
        XCTAssertEqual(KairoShortcutParser.keys(from: "Page Up"), ["Page Up"])
        XCTAssertEqual(KairoShortcutParser.keys(from: "Page Down"), ["Page Down"])
        XCTAssertEqual(KairoShortcutParser.keys(from: "F12"), ["F12"])
        XCTAssertEqual(KairoShortcutParser.keys(from: "F20"), ["F20"])
    }

    func testParserIgnoresWhitespace() {
        XCTAssertEqual(KairoShortcutParser.keys(from: "  ⌘ R  "), ["⌘", "R"])
        XCTAssertEqual(KairoShortcutParser.keys(from: ""), [])
        XCTAssertEqual(KairoShortcutParser.keys(from: "   "), [])
    }

    func testSpokenLabel() {
        XCTAssertEqual(
            KairoShortcutParser.spokenLabel(for: "⌘⇧P"),
            "Command Shift P"
        )
        XCTAssertEqual(KairoShortcutParser.spokenLabel(for: "Esc"), "Esc")
        XCTAssertEqual(KairoShortcutParser.spokenLabel(for: "⌘["), "Command [")
        XCTAssertEqual(KairoShortcutParser.spokenLabel(for: "⌃←"), "Control Left Arrow")
    }

    // MARK: - Tooltip Geometry

    func testTooltipCornerRadiusIsHalfTheHeight() {
        XCTAssertEqual(
            LayoutTokens.Tooltip.cornerRadius(forHeight: 26),
            13,
            accuracy: 0.0001
        )
        XCTAssertEqual(
            LayoutTokens.Tooltip.cornerRadius(forHeight: 0),
            0,
            accuracy: 0.0001
        )
    }

    func testTooltipCornerRadiusIsCappedByPillToken() {
        XCTAssertEqual(
            LayoutTokens.Tooltip.cornerRadius(forHeight: 4_000),
            RadiusTokens.pill,
            accuracy: 0.0001
        )
    }

    // MARK: - Shortcut Geometry

    func testCompactCapsAreDerivedFromStandardHeight() {
        XCTAssertEqual(LayoutTokens.Shortcut.keyHeight, 22)
        XCTAssertEqual(
            LayoutTokens.Shortcut.compactKeyHeight,
            LayoutTokens.Shortcut.keyHeight - SpacingTokens.xs
        )
        XCTAssertEqual(KairoShortcutSize.compact.keyHeight, 18)
    }

    func testCapMetricsStayProportional() {
        let standard = KairoShortcutSize.standard
        let compact = KairoShortcutSize.compact

        XCTAssertLessThan(compact.cornerRadius, standard.cornerRadius)
        XCTAssertLessThan(compact.horizontalPadding, standard.horizontalPadding)
        XCTAssertLessThan(compact.spacing, standard.spacing)

        XCTAssertEqual(
            standard.cornerRadius,
            LayoutTokens.Shortcut.keyCornerRadius(forHeight: standard.keyHeight),
            accuracy: 0.0001
        )
        XCTAssertEqual(
            compact.cornerRadius,
            standard.cornerRadius * (compact.keyHeight / standard.keyHeight),
            accuracy: 0.0001
        )
    }

    func testCapCornerRadiusLeavesRoomForNestedFill() {
        for size in KairoShortcutSize.allCases {
            XCTAssertGreaterThan(size.keyHeight, BorderTokens.hairlineBorder * 3)
            XCTAssertGreaterThan(size.cornerRadius, BorderTokens.hairlineBorder)
        }
    }

    // MARK: - Tokens

    func testTooltipTokens() {
        XCTAssertEqual(LayoutTokens.Tooltip.offset, SpacingTokens.xs)
        XCTAssertEqual(LayoutTokens.Tooltip.windowMargin, SpacingTokens.sm)
        XCTAssertEqual(LayoutTokens.Tooltip.contentSpacing, SpacingTokens.sm)
        XCTAssertEqual(LayoutTokens.Tooltip.paddingHorizontal, SpacingTokens.sm)
        XCTAssertEqual(LayoutTokens.Tooltip.paddingVertical, SpacingTokens.xs)
        XCTAssertEqual(AnimationTokens.tooltipFadeDuration, AnimationTokens.fast)
        XCTAssertEqual(TypographyTokens.tooltipLabelSize, TypographyTokens.sectionTitleSize)
        XCTAssertEqual(ShadowTokens.tooltipBlur, 4)
        XCTAssertEqual(ShadowTokens.tooltipOffsetY, 2)
    }

    // MARK: - Presenter

    func testPresenterRejectsEmptyContent() {
        XCTAssertFalse(KairoTooltipPresenter.hasContent(text: nil, shortcut: nil))
        XCTAssertFalse(KairoTooltipPresenter.hasContent(text: "  ", shortcut: "\n"))
        XCTAssertTrue(KairoTooltipPresenter.hasContent(text: "Split", shortcut: nil))
        XCTAssertTrue(KairoTooltipPresenter.hasContent(text: nil, shortcut: "⌘B"))
    }

    @MainActor
    func testPresenterKeepsOnePresentationAndLastPlacement() {
        let presenter = KairoTooltipPresenter()
        let owner = UUID()

        presenter.show(
            owner: owner,
            text: "Split",
            shortcut: "⌘B",
            edge: .bottom,
            offset: LayoutTokens.Tooltip.offset,
            anchor: CGRect(x: 10, y: 20, width: 30, height: 30),
            windowNumber: 1
        )

        XCTAssertEqual(presenter.presentation?.id, owner)
        XCTAssertEqual(presenter.presentation?.text, "Split")

        presenter.updateAnchor(
            owner: owner,
            anchor: CGRect(x: 10, y: 60, width: 30, height: 30)
        )
        XCTAssertEqual(presenter.presentation?.anchor.minY, 60)
        XCTAssertEqual(presenter.lastPresentation?.anchor.minY, 60)

        presenter.updateContent(owner: owner, text: "Stop", shortcut: "Esc")
        XCTAssertEqual(presenter.presentation?.text, "Stop")
        XCTAssertEqual(presenter.presentation?.shortcut, "Esc")

        presenter.hide(owner: owner)
        XCTAssertNil(presenter.presentation)
        XCTAssertEqual(presenter.lastPresentation?.id, owner)
        XCTAssertEqual(presenter.lastPresentation?.text, "Stop")

        presenter.dismiss()
        XCTAssertNil(presenter.presentation)
        XCTAssertNil(presenter.lastPresentation)
    }

    @MainActor
    func testPresenterIgnoresOtherOwners() {
        let presenter = KairoTooltipPresenter()
        let owner = UUID()
        let other = UUID()

        presenter.show(
            owner: owner,
            text: "Split",
            shortcut: nil,
            edge: .bottom,
            offset: LayoutTokens.Tooltip.offset,
            anchor: CGRect(x: 0, y: 0, width: 10, height: 10),
            windowNumber: 1
        )

        presenter.updateAnchor(
            owner: other,
            anchor: CGRect(x: 50, y: 50, width: 10, height: 10)
        )
        presenter.hide(owner: other)

        XCTAssertEqual(presenter.presentation?.id, owner)
        XCTAssertEqual(presenter.presentation?.anchor.minX, 0)
    }

    func testLocalAnchorConvertsWindowCoordinates() {
        let presentation = KairoTooltipPresentation(
            id: UUID(),
            text: "Split",
            shortcut: nil,
            edge: .bottom,
            offset: LayoutTokens.Tooltip.offset,
            anchor: CGRect(x: 100, y: 500, width: 40, height: 20),
            windowNumber: 1
        )

        let local = presentation.localAnchor(
            in: CGRect(x: 0, y: 0, width: 800, height: 600)
        )

        XCTAssertEqual(local, CGRect(x: 100, y: 80, width: 40, height: 20))
    }

    func testLocalAnchorUsesHostOrigin() {
        let presentation = KairoTooltipPresentation(
            id: UUID(),
            text: "Split",
            shortcut: nil,
            edge: .top,
            offset: LayoutTokens.Tooltip.offset,
            anchor: CGRect(x: 100, y: 500, width: 40, height: 20),
            windowNumber: 1
        )

        let local = presentation.localAnchor(
            in: CGRect(x: 20, y: 100, width: 760, height: 480)
        )

        XCTAssertEqual(local, CGRect(x: 80, y: 60, width: 40, height: 20))
    }

    @MainActor
    func testWindowProbeReportsFrameWhenResizedWithoutLayoutPass() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 800, height: 600),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        let probe = KairoTooltipWindowProbe.ProbeView(frame: .zero)
        let expectation = expectation(description: "Probe reports resized frame")
        var reportedFrame: CGRect = .zero
        var reportedWindowNumber = 0

        probe.onChange = { rect, windowNumber in
            reportedFrame = rect
            reportedWindowNumber = windowNumber
            expectation.fulfill()
        }

        window.contentView?.addSubview(probe)
        probe.setFrameSize(NSSize(width: 800, height: 600))

        wait(for: [expectation], timeout: 1.0)
        XCTAssertEqual(reportedFrame, CGRect(x: 0, y: 0, width: 800, height: 600))
        XCTAssertEqual(reportedWindowNumber, window.windowNumber)
    }

    @MainActor
    func testHoverTrackingHitTargetClipsToOwnBoundsAndDoesNotOverlapSiblings() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 120),
            styleMask: [.titled, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        let root = HStack(spacing: SpacingTokens.md) {
            Color.clear
                .frame(width: 80, height: 34)
                .kairoTooltip("First", shortcut: "⌘1")
            Color.clear
                .frame(width: 80, height: 34)
                .kairoTooltip("Second", shortcut: "⌘2")
            Color.clear
                .frame(width: 80, height: 34)
                .kairoTooltip("Third", shortcut: "⌘3")
        }
        .padding(SpacingTokens.lg)
        .frame(width: 400, height: 120)

        let hostingView = NSHostingView(rootView: root)
        window.contentView = hostingView
        window.layoutIfNeeded()
        hostingView.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.05))

        func collectTrackers(in view: NSView) -> [KairoHoverTrackingView] {
            var found: [KairoHoverTrackingView] = []
            if let tracker = view as? KairoHoverTrackingView {
                found.append(tracker)
            }
            for child in view.subviews {
                found.append(contentsOf: collectTrackers(in: child))
            }
            return found
        }

        let trackers = collectTrackers(in: hostingView)
        XCTAssertEqual(trackers.count, 3)

        for tracker in trackers {
            XCTAssertTrue(tracker.clipsToBounds)
            XCTAssertEqual(tracker.visibleRect, tracker.bounds)
            XCTAssertEqual(tracker.hitRect, tracker.bounds)
        }

        for target in trackers {
            let targetCenterInWindow = target.convert(
                NSPoint(x: target.bounds.midX, y: target.bounds.midY),
                to: nil
            )
            let hits = trackers.filter { candidate in
                let local = candidate.convert(targetCenterInWindow, from: nil)
                return candidate.hitRect.contains(local)
            }
            XCTAssertEqual(hits.count, 1)
            XCTAssertTrue(hits.first === target)
        }
    }

    // MARK: - View Rendering

    @MainActor
    func testShortcutAndTooltipViewsRenderPixelsInLightAndDarkAppearances() {
        let shortcut = KeyboardShortcuts.Shortcut(.z, modifiers: [.command, .shift])

        for scheme in [ColorScheme.light, .dark] {
            let shortcutRenderer = ImageRenderer(
                content: KairoShortcutView(shortcut, size: .standard)
                    .fixedSize()
                    .preferredColorScheme(scheme)
            )
            shortcutRenderer.scale = 2.0
            let shortcutImage = shortcutRenderer.cgImage
            XCTAssertNotNil(shortcutImage)
            XCTAssertGreaterThan(shortcutImage?.width ?? 0, 0)
            XCTAssertGreaterThan(shortcutImage?.height ?? 0, 0)

            let tooltipRenderer = ImageRenderer(
                content: KairoTooltipView("Undo", shortcut: "⌘Z")
                    .fixedSize()
                    .padding(SpacingTokens.sm)
                    .preferredColorScheme(scheme)
            )
            tooltipRenderer.scale = 2.0
            let tooltipImage = tooltipRenderer.cgImage
            XCTAssertNotNil(tooltipImage)
            XCTAssertGreaterThan(tooltipImage?.width ?? 0, 0)
            XCTAssertGreaterThan(tooltipImage?.height ?? 0, 0)
        }
    }
}
