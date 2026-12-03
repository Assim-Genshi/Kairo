import AppKit
import SwiftUI

/// Reliable AppKit pointer tracker for hover-driven tooltips and chrome.
///
/// SwiftUI's `.onHover` can miss enter/exit crossings inside translucent windows or
/// panels. `KairoHoverTrackingView` pairs an `NSTrackingArea` with a lightweight
/// window-coordinate pointer check so exits are never missed and views appearing
/// under a stationary cursor still report hover. The view is click-through
/// (`hitTest` returns `nil`) so the anchor keeps all clicks and gestures.
final class KairoHoverTrackingView: NSView {
    private static let pointerPollingInterval: TimeInterval = 0.08
    private static let pointerPollingTolerance: TimeInterval = 0.02

    /// Called with `(isHovered, anchorFrameInWindowCoordinates, windowNumber)`.
    var onHoverChanged: (@MainActor (Bool, CGRect, Int) -> Void)?

    private var trackingArea: NSTrackingArea?
    nonisolated(unsafe) private var pointerTimer: Timer?
    private(set) var isInside = false
    private var lastReportedRect: CGRect?
    private var lastReportedHover: Bool?

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        clipsToBounds = true
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        wantsLayer = true
        clipsToBounds = true
    }

    deinit {
        pointerTimer?.invalidate()
    }

    /// Clipped visible portion of this tracking view in local coordinates.
    ///
    /// On macOS 14+, `NSView.clipsToBounds` defaults to `false`, which leaves
    /// `visibleRect` expanded to the full enclosing window unless clipped.
    /// Intersecting with `bounds` ensures hover hit-testing never escapes the
    /// anchor's frame while still respecting ancestor clip views such as `ScrollView`.
    var hitRect: CGRect {
        bounds.intersection(visibleRect)
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()

        if let trackingArea {
            removeTrackingArea(trackingArea)
        }

        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingArea = area

        refreshPointerState()
        reportAnchorIfMoved()
    }

    override func layout() {
        super.layout()
        refreshPointerState()
        reportAnchorIfMoved()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()

        if window == nil {
            stopPointerPolling()
        } else {
            startPointerPolling()
        }

        refreshPointerState()
        reportAnchorIfMoved()
    }

    override func mouseEntered(with event: NSEvent) {
        guard let window, !hitRect.isEmpty else { return }
        guard !isOccludedBySiblingWindow(window, screenPoint: NSEvent.mouseLocation) else { return }
        guard !isInside else { return }

        isInside = true
        report(hovering: true)
    }

    override func mouseExited(with event: NSEvent) {
        guard isInside else { return }

        isInside = false
        report(hovering: false)
    }

    private func startPointerPolling() {
        guard pointerTimer == nil else { return }

        let timer = Timer(
            timeInterval: Self.pointerPollingInterval,
            repeats: true
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refreshPointerState()
                self?.reportAnchorIfMoved()
            }
        }
        timer.tolerance = Self.pointerPollingTolerance
        RunLoop.main.add(timer, forMode: .common)
        pointerTimer = timer
    }

    private func stopPointerPolling() {
        pointerTimer?.invalidate()
        pointerTimer = nil
    }

    /// Anchor frame in AppKit window coordinates (bottom-left origin).
    private var anchorRect: CGRect? {
        guard window != nil else { return nil }
        return convert(bounds, to: nil)
    }

    private func report(hovering: Bool) {
        if let window, let rect = anchorRect {
            lastReportedRect = rect
            lastReportedHover = hovering
            onHoverChanged?(hovering, rect, window.windowNumber)
        } else if !hovering {
            lastReportedHover = false
            onHoverChanged?(false, lastReportedRect ?? .zero, 0)
        }
    }

    private func reportAnchorIfMoved() {
        guard isInside, let window, let rect = anchorRect, rect != lastReportedRect else {
            return
        }

        lastReportedRect = rect
        let windowNumber = window.windowNumber

        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.isInside else { return }
                self.onHoverChanged?(true, rect, windowNumber)
            }
        }
    }

    private func refreshPointerState() {
        guard let window else {
            updateInside(false)
            return
        }

        let currentHitRect = hitRect
        guard !currentHitRect.isEmpty else {
            updateInside(false)
            return
        }

        let screenPoint = NSEvent.mouseLocation
        guard !isOccludedBySiblingWindow(window, screenPoint: screenPoint) else {
            updateInside(false)
            return
        }

        let windowPoint = window.convertPoint(fromScreen: screenPoint)
        let localPoint = convert(windowPoint, from: nil)

        updateInside(currentHitRect.contains(localPoint))
    }

    private func isOccludedBySiblingWindow(_ window: NSWindow, screenPoint: NSPoint) -> Bool {
        let frontWindowNumber = NSWindow.windowNumber(
            at: screenPoint,
            belowWindowWithWindowNumber: 0
        )
        guard frontWindowNumber != window.windowNumber else { return false }
        return NSApp.windows.contains { $0.windowNumber == frontWindowNumber }
    }

    private func updateInside(_ inside: Bool) {
        guard inside != isInside else { return }

        isInside = inside
        guard inside != lastReportedHover else { return }

        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.isInside == inside else { return }
                self.report(hovering: inside)
            }
        }
    }
}

/// Bridges `KairoHoverTrackingView` into SwiftUI as a click-through overlay.
struct KairoHoverTracking: NSViewRepresentable {
    let onHoverChanged: @MainActor (Bool, CGRect, Int) -> Void

    func makeNSView(context: Context) -> KairoHoverTrackingView {
        let view = KairoHoverTrackingView()
        view.onHoverChanged = onHoverChanged
        return view
    }

    func updateNSView(_ nsView: KairoHoverTrackingView, context: Context) {
        nsView.onHoverChanged = onHoverChanged
    }
}
