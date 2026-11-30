import Foundation

/// A concrete window selected by the user as a recording target.
public struct PickedWindow: Equatable, Hashable, Codable, Sendable {
    public let id: UInt32
    public let app: String
    public let title: String
    public let displayID: UInt32

    public init(id: UInt32, app: String, title: String, displayID: UInt32) {
        self.id = id
        self.app = app
        self.title = title
        self.displayID = displayID
    }

    public var displayLabel: String {
        if title.isEmpty {
            return app
        }
        return "\(app) — \(title)"
    }
}
