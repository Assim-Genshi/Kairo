import AppKit
import SwiftUI

/// Transparent AppKit hit area that drags its window and shows the open hand on hover and
/// the closed hand while dragging. Reports pointer hover to SwiftUI.
public struct KairoWindowDragHandleArea: NSViewRepresentable {
    public let onHoverChange: (Bool) -> Void

    public init(onHoverChange: @escaping (Bool) -> Void) {
        self.onHoverChange = onHoverChange
    }

    public func makeNSView(context: Context) -> KairoWindowDragHandleView {
        let view = KairoWindowDragHandleView()
        view.onHoverChange = onHoverChange
        return view
    }

    public func updateNSView(_ nsView: KairoWindowDragHandleView, context: Context) {
        nsView.onHoverChange = onHoverChange
    }
}

public final class KairoWindowDragHandleView: NSView {
    var onHoverChange: (Bool) -> Void = { _ in }
    private var trackingArea: NSTrackingArea?

    public override var mouseDownCanMoveWindow: Bool { false }

    public override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    public override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea { removeTrackingArea(trackingArea) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .cursorUpdate, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingArea = area
    }

    public override func resetCursorRects() {
        addCursorRect(bounds, cursor: .openHand)
    }

    public override func cursorUpdate(with event: NSEvent) {
        NSCursor.openHand.set()
    }

    public override func mouseEntered(with event: NSEvent) {
        NSCursor.openHand.set()
        onHoverChange(true)
    }

    public override func mouseExited(with event: NSEvent) {
        onHoverChange(false)
    }

    public override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        NSCursor.closedHand.push()
        window.performDrag(with: event)
        NSCursor.pop()

        // The drag loop swallows mouse-up and exit events, so re-sync hover and cursor.
        let location = convert(window.mouseLocationOutsideOfEventStream, from: nil)
        let isInside = bounds.contains(location)
        onHoverChange(isInside)
        (isInside ? NSCursor.openHand : NSCursor.arrow).set()
    }
}
