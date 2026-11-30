import CoreGraphics
import Foundation

/// User-facing description of a connected macOS display.
public struct DisplayOption: Identifiable, Equatable, Hashable, Sendable {
    public let id: UInt32
    public let name: String
    public let widthPoints: Int
    public let heightPoints: Int
    public let isMain: Bool

    public init(
        id: UInt32,
        name: String,
        widthPoints: Int,
        heightPoints: Int,
        isMain: Bool
    ) {
        self.id = id
        self.name = name
        self.widthPoints = widthPoints
        self.heightPoints = heightPoints
        self.isMain = isMain
    }

    public var boundsSize: CGSize {
        CGSize(width: CGFloat(max(0, widthPoints)), height: CGFloat(max(0, heightPoints)))
    }

    public var menuLabel: String {
        if widthPoints > 0, heightPoints > 0 {
            return "\(name) (\(widthPoints)×\(heightPoints))"
        }
        return name
    }
}
