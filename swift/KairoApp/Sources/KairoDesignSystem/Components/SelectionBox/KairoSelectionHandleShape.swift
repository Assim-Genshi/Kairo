import SwiftUI

/// Custom curved L-bracket corner handle geometry exported from a `122×122` SVG (`bottomLeft` orientation).
public struct KairoSelectionHandleShape: Shape {
    public static let viewBoxSize: CGFloat = 122
    public static let armWidth: CGFloat = 52

    /// Distance from the handle's center (`61`) to the arm centerline (`armWidth / 2 = 26`),
    /// normalized to `viewBoxSize`, so both arms sit centered directly on the selection border.
    public static let borderCenterOffsetFraction: CGFloat = ((viewBoxSize - armWidth) * 0.5) / viewBoxSize

    public init() {}

    public func path(in rect: CGRect) -> Path {
        let sx = rect.width / Self.viewBoxSize
        let sy = rect.height / Self.viewBoxSize

        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }

        var path = Path()
        path.move(to: point(52, 29))
        path.addCurve(
            to: point(93, 70),
            control1: point(52, 51.6436747),
            control2: point(70.3563253, 70)
        )
        path.addLine(to: point(96, 70))
        path.addCurve(
            to: point(122, 96),
            control1: point(110.359403, 70),
            control2: point(122, 81.6405965)
        )
        path.addCurve(
            to: point(96, 122),
            control1: point(122, 110.359403),
            control2: point(110.359403, 122)
        )
        path.addLine(to: point(93, 122))
        path.addCurve(
            to: point(0, 29),
            control1: point(41.6375183, 122),
            control2: point(0, 80.3624817)
        )
        path.addLine(to: point(0, 26))
        path.addCurve(
            to: point(26, 0),
            control1: point(0, 11.6405965),
            control2: point(11.6405965, 0)
        )
        path.addCurve(
            to: point(52, 26),
            control1: point(40.3594035, 0),
            control2: point(52, 11.6405965)
        )
        path.addLine(to: point(52, 29))
        path.closeSubpath()
        return path
    }
}
