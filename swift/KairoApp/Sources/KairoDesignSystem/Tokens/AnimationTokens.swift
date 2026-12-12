import SwiftUI

/// Animation durations, springs, press scales, color transitions, and modal/tooltip timing tokens.
public enum AnimationTokens {
    /// Hover tint feedback duration (150ms).
    public static let fast: Double = 0.15

    /// Standard duration for theme and state color transitions (300ms).
    public static let defaultColorTransitionDuration: Double = 0.30

    /// Standard duration for tab selection transitions (300ms).
    public static let tabSelectionDuration: Double = 0.30

    /// Half-cycle duration for the live recording indicator dot pulse.
    public static let recordingDotBlinkDuration: Double = 0.75

    public static let tooltipDelay: Double = 0.45
    public static let tooltipFadeDuration: Double = fast
    public static let tooltipPresentationScale: CGFloat = 0.95
    public static let tooltipPresentationBounce: Double = 0.12
    public static let modalDuration: Double = 0.22

    /// One display frame (60Hz). Used to let a view's shell paint before lazy content is resolved.
    public static let lazyContentDelay: Double = 1.0 / 60.0
    public static let trafficLightSlideDuration: Double = 0.34
    public static let trafficLightSlideBounce: CGFloat = 0.12

    public static let fastAnimation: Animation = .easeOut(duration: fast)
    public static let colorTransition: Animation = .easeInOut(duration: defaultColorTransitionDuration)
    public static let tabSelection: Animation = .easeInOut(duration: tabSelectionDuration)
    public static let interactiveSpring: Animation = .spring(response: 0.30, dampingFraction: 0.86)
    public static let toolbarMorph: Animation = .spring(response: 0.34, dampingFraction: 0.88)
    public static let recordingDotBlink: Animation = .easeInOut(duration: recordingDotBlinkDuration)
    public static let pressScale: CGFloat = 0.97
}
