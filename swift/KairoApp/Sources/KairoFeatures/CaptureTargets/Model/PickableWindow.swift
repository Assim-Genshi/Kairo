import CoreGraphics
import KairoKit

/// Candidate window displayed on a per-display picker overlay, in display-local top-left points.
public struct PickableWindow: Identifiable, Equatable, Hashable, Sendable {
    public let id: UInt32
    public let app: String
    public let title: String
    public let displayID: UInt32
    public let rect: CGRect
    public let zOrder: Int

    public init(
        id: UInt32,
        app: String,
        title: String,
        displayID: UInt32,
        rect: CGRect,
        zOrder: Int
    ) {
        self.id = id
        self.app = app
        self.title = title
        self.displayID = displayID
        self.rect = rect
        self.zOrder = zOrder
    }

    public init(dto: PickableWindowDto) {
        self.id = dto.id
        self.app = dto.app
        self.title = dto.title
        self.displayID = dto.displayId
        self.rect = CGRect(x: dto.x, y: dto.y, width: dto.width, height: dto.height)
        self.zOrder = Int(dto.zOrder)
    }

    public var pickedWindow: PickedWindow {
        PickedWindow(id: id, app: app, title: title, displayID: displayID)
    }
}
