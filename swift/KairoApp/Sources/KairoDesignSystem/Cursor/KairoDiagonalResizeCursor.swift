import AppKit

/// Diagonal double-arrow resize cursors (not available as public `NSCursor`s before macOS 15).
@MainActor
enum KairoDiagonalResizeCursor {
    static let northWestSouthEast = make(isNorthWestSouthEast: true)
    static let northEastSouthWest = make(isNorthWestSouthEast: false)

    private static func make(isNorthWestSouthEast: Bool) -> NSCursor {
        let side = LayoutTokens.Cursor.diagonalResizeSize
        let inset = LayoutTokens.Cursor.diagonalResizeInset
        let size = NSSize(width: side, height: side)

        let image = NSImage(size: size, flipped: false) { _ in
            let first = isNorthWestSouthEast ? NSPoint(x: inset, y: side - inset) : NSPoint(x: side - inset, y: side - inset)
            let second = isNorthWestSouthEast ? NSPoint(x: side - inset, y: inset) : NSPoint(x: inset, y: inset)

            let path = NSBezierPath()
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            appendArrow(to: path, tip: first, from: second)
            appendArrow(to: path, tip: second, from: first)

            NSColor.black.setStroke()
            path.lineWidth = LayoutTokens.Cursor.diagonalResizeOutlineWidth
            path.stroke()

            NSColor.white.setStroke()
            path.lineWidth = LayoutTokens.Cursor.diagonalResizeFillWidth
            path.stroke()
            return true
        }

        return NSCursor(image: image, hotSpot: NSPoint(x: side / 2, y: side / 2))
    }

    /// Adds the shaft ending at `tip` plus the two barbs of its arrowhead.
    private static func appendArrow(to path: NSBezierPath, tip: NSPoint, from tail: NSPoint) {
        path.move(to: tail)
        path.line(to: tip)

        let angle = atan2(tail.y - tip.y, tail.x - tip.x)
        let barb = LayoutTokens.Cursor.diagonalResizeBarbLength
        for delta in [CGFloat.pi / 4, -CGFloat.pi / 4] {
            path.move(to: tip)
            path.line(to: NSPoint(
                x: tip.x + barb * cos(angle + delta),
                y: tip.y + barb * sin(angle + delta)
            ))
        }
    }
}
