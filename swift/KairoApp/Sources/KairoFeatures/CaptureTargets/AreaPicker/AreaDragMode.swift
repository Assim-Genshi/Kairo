import CoreGraphics

/// Active drag gesture mode inside `AreaSelectionModel`.
public enum AreaDragMode: Equatable, Sendable {
    case new(anchor: CGPoint)
    case move(offset: CGSize, originalSize: CGSize)
    case resize(oppositeAnchor: CGPoint)
}
