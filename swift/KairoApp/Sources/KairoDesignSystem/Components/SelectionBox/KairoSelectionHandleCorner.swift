import CoreGraphics
import SwiftUI

/// Corners of a resizable rectangular selection overlay (area picker, crop modal, mask overlay).
public enum KairoSelectionHandleCorner: CaseIterable, Hashable, Sendable {
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight

    public var handleRotation: Angle {
        switch self {
        case .bottomLeft: .degrees(0)
        case .topLeft: .degrees(90)
        case .topRight: .degrees(180)
        case .bottomRight: .degrees(270)
        }
    }

    /// Returns the view center of the rotated L-bracket handle so both arm centerlines
    /// sit directly on the selection rectangle border at `cornerPoint`.
    public func handleCenter(
        at cornerPoint: CGPoint,
        handleSize: CGFloat = LayoutTokens.Picker.cornerHandleSize
    ) -> CGPoint {
        let inset = KairoSelectionHandleShape.borderCenterOffsetFraction * handleSize
        return switch self {
        case .bottomLeft: CGPoint(x: cornerPoint.x + inset, y: cornerPoint.y - inset)
        case .topLeft: CGPoint(x: cornerPoint.x + inset, y: cornerPoint.y + inset)
        case .topRight: CGPoint(x: cornerPoint.x - inset, y: cornerPoint.y + inset)
        case .bottomRight: CGPoint(x: cornerPoint.x - inset, y: cornerPoint.y - inset)
        }
    }

    public func point(in rect: CGRect) -> CGPoint {
        switch self {
        case .topLeft: CGPoint(x: rect.minX, y: rect.minY)
        case .topRight: CGPoint(x: rect.maxX, y: rect.minY)
        case .bottomLeft: CGPoint(x: rect.minX, y: rect.maxY)
        case .bottomRight: CGPoint(x: rect.maxX, y: rect.maxY)
        }
    }

    public func oppositePoint(in rect: CGRect) -> CGPoint {
        switch self {
        case .topLeft: CGPoint(x: rect.maxX, y: rect.maxY)
        case .topRight: CGPoint(x: rect.minX, y: rect.maxY)
        case .bottomLeft: CGPoint(x: rect.maxX, y: rect.minY)
        case .bottomRight: CGPoint(x: rect.minX, y: rect.minY)
        }
    }

    public var cursor: KairoCursor {
        switch self {
        case .topLeft, .bottomRight: .resizeNorthWestSouthEast
        case .topRight, .bottomLeft: .resizeNorthEastSouthWest
        }
    }

    /// Returns the closest corner within `hitRadius` of `point`, if any.
    public static func near(
        _ point: CGPoint,
        in rect: CGRect,
        hitRadius: CGFloat = LayoutTokens.Picker.cornerHitRadius
    ) -> KairoSelectionHandleCorner? {
        var bestCorner: KairoSelectionHandleCorner?
        var bestDistance = hitRadius

        for corner in allCases {
            let cornerPoint = corner.point(in: rect)
            let distance = hypot(cornerPoint.x - point.x, cornerPoint.y - point.y)
            if distance <= bestDistance {
                bestDistance = distance
                bestCorner = corner
            }
        }
        return bestCorner
    }
}
