import AppKit
import SwiftUI

/// Invisible background that drives the pointer over its area from a location-based provider.
///
/// A local event monitor (instead of cursor rects) keeps the cursor correct while the mouse
/// button is held, in inactive apps, and across SwiftUI-driven state changes.
/// The provider receives the pointer in top-left-origin local coordinates and returns
/// `nil` to leave the cursor untouched.
public struct KairoCursorTracker: NSViewRepresentable {
    public let cursorAt: (CGPoint) -> KairoCursor?

    public init(cursorAt: @escaping (CGPoint) -> KairoCursor?) {
        self.cursorAt = cursorAt
    }

    public func makeNSView(context: Context) -> KairoCursorTrackingView {
        let view = KairoCursorTrackingView()
        view.cursorAt = cursorAt
        return view
    }

    public func updateNSView(_ nsView: KairoCursorTrackingView, context: Context) {
        nsView.cursorAt = cursorAt
    }
}

public final class KairoCursorTrackingView: NSView {
    var cursorAt: (CGPoint) -> KairoCursor? = { _ in nil }
    private var monitor: Any?

    public override var isFlipped: Bool { true }

    public override func hitTest(_ point: NSPoint) -> NSView? { nil }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        removeMonitor()
        guard window != nil else { return }

        let events: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDown, .leftMouseDragged, .leftMouseUp]
        monitor = NSEvent.addLocalMonitorForEvents(matching: events) { [weak self] event in
            self?.handle(event)
            return event
        }
    }

    deinit {
        if let monitor { NSEvent.removeMonitor(monitor) }
    }

    private func removeMonitor() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    private func handle(_ event: NSEvent) {
        apply(for: event)
        if event.type == .leftMouseUp {
            // Drag state is cleared by SwiftUI after this monitor runs; re-evaluate once it has.
            DispatchQueue.main.async { [weak self] in self?.apply(for: event) }
        }
    }

    private func apply(for event: NSEvent) {
        guard let window, event.window === window else { return }
        let point = convert(event.locationInWindow, from: nil)
        guard bounds.contains(point), let cursor = cursorAt(point) else { return }
        MainActor.assumeIsolated {
            cursor.nsCursor.set()
        }
    }
}
