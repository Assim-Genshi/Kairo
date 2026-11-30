import CoreGraphics

/// Pure frontmost-wins hit-tester for candidate windows on a display.
public enum WindowHitTester {
    public static func window(
        at point: CGPoint,
        onDisplay displayID: UInt32,
        in windows: [PickableWindow]
    ) -> PickableWindow? {
        windows
            .filter { $0.displayID == displayID && $0.rect.contains(point) }
            .min { $0.zOrder < $1.zOrder }
    }
}
