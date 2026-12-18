import SwiftUI

/// Even-odd `Shape` that dims an entire canvas while cutting out an optional continuous-corner rectangle.
public struct KairoDimCutoutShape: Shape {
    public var cutout: CGRect
    public var hasCutout: Bool
    public var cornerRadius: CGFloat

    public init(cutout: CGRect?, cornerRadius: CGFloat) {
        self.cutout = cutout ?? .zero
        self.hasCutout = cutout != nil
        self.cornerRadius = cornerRadius
    }

    public var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get {
            AnimatablePair(
                AnimatablePair(cutout.origin.x, cutout.origin.y),
                AnimatablePair(cutout.size.width, cutout.size.height)
            )
        }
        set {
            cutout = CGRect(
                x: newValue.first.first,
                y: newValue.first.second,
                width: max(0, newValue.second.first),
                height: max(0, newValue.second.second)
            )
        }
    }

    public func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addRect(rect)
        if hasCutout, cutout.width > 0, cutout.height > 0 {
            let clamped = cutout.intersection(rect)
            if !clamped.isNull, !clamped.isEmpty {
                let radius = max(0, min(cornerRadius, min(clamped.width, clamped.height) * 0.5))
                path.addRoundedRect(
                    in: clamped,
                    cornerSize: CGSize(width: radius, height: radius),
                    style: .continuous
                )
            }
        }
        return path
    }
}
