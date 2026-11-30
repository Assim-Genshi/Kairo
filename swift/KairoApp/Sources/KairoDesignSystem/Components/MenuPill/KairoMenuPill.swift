import SwiftUI

/// Standalone floating pill that opens a native menu when clicked, matching `KairoHintPill`'s
/// translucent/solid surface, hairline reflection border, and visibility transitions.
public struct KairoMenuPill<MenuContent: View>: View {
    private let title: String
    private let icon: KairoIcon?
    private let tone: KairoHintPillTone
    private let isPlaceholder: Bool
    private let isVisible: Bool
    private let accessibilityLabelText: String?
    private let onHoverChange: ((Bool) -> Void)?
    private let menuContent: () -> MenuContent

    @Environment(\.kairoIsTranslucent) private var isTranslucent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false

    public init(
        _ title: String,
        icon: KairoIcon? = nil,
        tone: KairoHintPillTone = .neutral,
        isPlaceholder: Bool = false,
        isVisible: Bool = true,
        accessibilityLabel: String? = nil,
        onHoverChange: ((Bool) -> Void)? = nil,
        @ViewBuilder content: @escaping () -> MenuContent
    ) {
        self.title = title
        self.icon = icon
        self.tone = tone
        self.isPlaceholder = isPlaceholder
        self.isVisible = isVisible
        self.accessibilityLabelText = accessibilityLabel
        self.onHoverChange = onHoverChange
        self.menuContent = content
    }

    public var body: some View {
        Menu {
            menuContent()
        } label: {
            pillLabel
                .padding(.horizontal, LayoutTokens.HintPill.horizontalPadding)
                .padding(.vertical, LayoutTokens.HintPill.verticalPadding)
                .contentShape(.rect(cornerRadius: LayoutTokens.HintPill.cornerRadius, style: .continuous))
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .frame(maxWidth: LayoutTokens.HintPill.maxWidth)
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
        .opacity(isVisible ? 1.0 : 0.0)
        .allowsHitTesting(isVisible)
        .accessibilityHidden(!isVisible)
        .accessibilityLabel(accessibilityLabelText ?? title)
        .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isVisible)
        .onHover { hovering in
            isHovered = hovering
            onHoverChange?(hovering)
        }
    }

    private var pillLabel: some View {
        HStack(spacing: SpacingTokens.Stack.tight) {
            if let icon {
                ZStack {
                    KairoIconView(icon, size: LayoutTokens.HintPill.iconSize)
                        .foregroundStyle(isEnabled ? tone.iconColor : ColorTokens.contentDimmed)
                        .opacity(isEnabled && isHovered && tone == .neutral ? 0.0 : 1.0)

                    KairoIconView(icon, size: LayoutTokens.HintPill.iconSize)
                        .foregroundStyle(ColorTokens.contentPrimary)
                        .opacity(isEnabled && isHovered && tone == .neutral ? 1.0 : 0.0)
                }
                .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
            }

            ZStack(alignment: .leading) {
                Text(title)
                    .foregroundStyle(
                        isEnabled
                            ? (isPlaceholder ? ColorTokens.contentSecondary : ColorTokens.contentPrimary)
                            : ColorTokens.contentDimmed
                    )
                    .opacity(isEnabled && isPlaceholder && isHovered ? 0.0 : 1.0)

                Text(title)
                    .foregroundStyle(ColorTokens.contentPrimary)
                    .opacity(isEnabled && isPlaceholder && isHovered ? 1.0 : 0.0)
            }
            .font(TypographyTokens.controlLabelCompact)
            .lineLimit(1)
            .truncationMode(.tail)
            .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)

            ZStack {
                KairoIconView(.chevronDown, size: LayoutTokens.HintPill.chevronSize)
                    .foregroundStyle(isEnabled ? ColorTokens.contentSecondary : ColorTokens.contentDimmed)
                    .opacity(isEnabled && isHovered ? 0.0 : 1.0)

                KairoIconView(.chevronDown, size: LayoutTokens.HintPill.chevronSize)
                    .foregroundStyle(ColorTokens.contentPrimary)
                    .opacity(isEnabled && isHovered ? 1.0 : 0.0)
            }
            .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
        }
    }
}

#if DEBUG
#Preview("KairoMenuPill") {
    VStack(spacing: SpacingTokens.Stack.regular) {
        KairoMenuPill("Built-in Retina Display", icon: .fullscreen) {
            Button("Built-in Retina Display (1440×900)") {}
            Button("Studio Display (2560×1440)") {}
        }

        KairoMenuPill("Choose Window", icon: .appWindowMac, isPlaceholder: true) {
            Button("Pick Window on Screen…") {}
            Divider()
            Button("Safari — Docs") {}
        }
    }
    .padding(SpacingTokens.xl)
    .background(ColorTokens.secondary)
}
#endif
