import CoreGraphics
import Foundation

/// A display-local capture region (points, top-left origin) selected by the user.
public struct AreaSelection: Equatable, Hashable, Codable, Sendable {
    public let displayID: UInt32
    public let rect: CGRect

    public init(displayID: UInt32, rect: CGRect) {
        self.displayID = displayID
        self.rect = rect
    }

    private enum CodingKeys: String, CodingKey {
        case displayID
        case x
        case y
        case width
        case height
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.displayID = try container.decode(UInt32.self, forKey: .displayID)
        let x = try container.decode(Double.self, forKey: .x)
        let y = try container.decode(Double.self, forKey: .y)
        let width = try container.decode(Double.self, forKey: .width)
        let height = try container.decode(Double.self, forKey: .height)
        self.rect = CGRect(x: x, y: y, width: width, height: height).standardized
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        let normalized = rect.standardized
        try container.encode(displayID, forKey: .displayID)
        try container.encode(Double(normalized.origin.x), forKey: .x)
        try container.encode(Double(normalized.origin.y), forKey: .y)
        try container.encode(Double(normalized.size.width), forKey: .width)
        try container.encode(Double(normalized.size.height), forKey: .height)
    }
}
