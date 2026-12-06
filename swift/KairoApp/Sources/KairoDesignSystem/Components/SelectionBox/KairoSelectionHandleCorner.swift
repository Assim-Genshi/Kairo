import CoreGraphics

/// Corners of a resizable rectangular selection overlay (area picker, crop modal, mask overlay).
public enum KairoSelectionHandleCorner: CaseIterable, Hashable, Sendable {
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight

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
