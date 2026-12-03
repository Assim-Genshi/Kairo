import AppKit

/// Semantic pointer styles used across Kairo's floating toolbar and capture overlays.
public enum KairoCursor: Equatable, Sendable {
    case arrow
    /// "+" cursor for starting a new area selection.
    case crosshair
    /// Open hand: hovering something draggable.
    case openHand
    /// Closed hand: actively dragging.
    case closedHand
    /// Diagonal resize running top-left ↔ bottom-right.
    case resizeNorthWestSouthEast
    /// Diagonal resize running top-right ↔ bottom-left.
    case resizeNorthEastSouthWest
    /// Horizontal resize for timeline trim handles.
    case resizeLeftRight
    /// Pointing hand for interactive badges and handles.
    case pointingHand

    @MainActor
    public var nsCursor: NSCursor {
        switch self {
        case .arrow: .arrow
        case .crosshair: .crosshair
        case .openHand: .openHand
        case .closedHand: .closedHand
        case .resizeNorthWestSouthEast: KairoDiagonalResizeCursor.northWestSouthEast
        case .resizeNorthEastSouthWest: KairoDiagonalResizeCursor.northEastSouthWest
        case .resizeLeftRight: .resizeLeftRight
        case .pointingHand: .pointingHand
        }
    }
}
