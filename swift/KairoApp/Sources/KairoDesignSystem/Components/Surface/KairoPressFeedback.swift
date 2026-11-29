import SwiftUI

private struct KairoPressFeedbackModifier: ViewModifier {
    let isPressed: Bool
    let dimsWhenDisabled: Bool

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var activePress: Bool {
        isEnabled && isPressed
    }

    func body(content: Content) -> some View {
        content
            .scaleEffect(activePress && !reduceMotion ? AnimationTokens.pressScale : 1.0)
            .opacity(
                isEnabled
                    ? (activePress && reduceMotion ? OpacityTokens.pressedReducedMotion : 1.0)
                    : (dimsWhenDisabled ? OpacityTokens.disabled : 1.0)
            )
            .animation(reduceMotion ? nil : AnimationTokens.interactiveSpring, value: activePress)
    }
}

public extension View {
    /// Applies Kairo's shared press-scale spring feedback (and reduced-motion / disabled opacity).
    func kairoPressFeedback(isPressed: Bool, dimsWhenDisabled: Bool = true) -> some View {
        modifier(KairoPressFeedbackModifier(isPressed: isPressed, dimsWhenDisabled: dimsWhenDisabled))
    }
}
