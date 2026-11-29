import SwiftUI

/// Motion and micro-interaction tokens.
public enum MotionTokens {
    public static let interactiveSpring: Animation = .spring(response: 0.24, dampingFraction: 0.82)
    public static let quickEase: Animation = .easeOut(duration: 0.14)
    public static let pressScale: CGFloat = 0.97
    public static let disabledOpacity: Double = 0.45
}
