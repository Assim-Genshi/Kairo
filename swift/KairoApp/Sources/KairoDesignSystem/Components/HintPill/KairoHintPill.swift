import SwiftUI

/// Standalone floating pill for inline hints, picker instructions, permission notices,
/// and non-blocking status feedback across Kairo.
public struct KairoHintPill: View {
    private let message: String
    private let icon: KairoIcon?
    private let tone: KairoHintPillTone
    private let action: KairoHintPillAction?
    private let onDismiss: (() -> Void)?
    private let isVisible: Bool

    @Environment(\.kairoIsTranslucent) private var isTranslucent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        _ message: String,
        icon: KairoIcon? = nil,
        tone: KairoHintPillTone = .neutral,
        action: KairoHintPillAction? = nil,
        onDismiss: (() -> Void)? = nil,
        isVisible: Bool = true
    ) {
        self.message = message
        self.icon = icon
        self.tone = tone
        self.action = action
        self.onDismiss = onDismiss
        self.isVisible = isVisible
    }

    public var body: some View {
        KairoMaxWidthLayout(maxWidth: LayoutTokens.HintPill.maxWidth) {
            HStack(spacing: SpacingTokens.Stack.tight) {
                if let icon {
                    KairoIconView(icon, size: LayoutTokens.HintPill.iconSize)
                        .foregroundStyle(tone.iconColor)
                }

                Text(message)
                    .font(TypographyTokens.controlLabelCompact)
                    .foregroundStyle(ColorTokens.contentPrimary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                if let action {
                    KairoButton(
                        action.title,
                        variant: action.variant,
                        size: .compact,
                        action: action.handler
                    )
                }

                if let onDismiss {
                    KairoButton(
                        icon: .x,
                        accessibilityLabel: "Dismiss",
                        variant: .secondary,
                        size: .compact,
                        action: onDismiss
                    )
                }
            }
            .padding(.horizontal, LayoutTokens.HintPill.horizontalPadding)
            .padding(.vertical, LayoutTokens.HintPill.verticalPadding)
            .frame(minHeight: LayoutTokens.Controls.compactHeight)
            .background {
                ZStack {
                    if isTranslucent && isVisible {
                        VisualEffectBackground(cornerRadius: LayoutTokens.HintPill.cornerRadius)
                            .allowsHitTesting(false)
                            .transition(.opacity)
                    }

                    ColorTokens.primary
                        .opacity(isTranslucent ? TranslucentStyleTokens.tintValue : 1.0)
                }
                .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isTranslucent)
            }
            .clipShape(.rect(cornerRadius: LayoutTokens.HintPill.cornerRadius, style: .continuous))
            .kairoReflectionBorder(
                cornerRadius: LayoutTokens.HintPill.cornerRadius,
                bottom: tone.borderBottomColor
            )
            .shadow(
                color: ColorTokens.shadowToolbar,
                radius: ShadowTokens.toolbarBlur,
                y: ShadowTokens.toolbarOffsetY
            )
        }
        .opacity(isVisible ? 1.0 : 0.0)
        .allowsHitTesting(isVisible)
        .accessibilityHidden(!isVisible)
        .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isVisible)
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoHintPill") {
    VStack(spacing: SpacingTokens.Stack.regular) {
        KairoHintPill("400 × 300")
        KairoHintPill("Click a window to choose it · Esc to cancel", icon: .appWindowMac)
        KairoHintPill(
            "Screen Recording access is required.",
            icon: .record,
            tone: .accent,
            action: KairoHintPillAction(title: "Open Settings") {},
            onDismiss: {}
        )
    }
    .padding(SpacingTokens.xl)
    .background(ColorTokens.secondary)
}
#endif
