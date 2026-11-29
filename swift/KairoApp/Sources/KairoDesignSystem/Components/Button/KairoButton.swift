import SwiftUI

/// Primary/secondary Kairo action button with optional leading Kubai icon or 1:1 icon-only layout.
public struct KairoButton: View {
    private let title: String?
    private let icon: KairoIcon?
    private let accessibilityTitle: String
    private let variant: KairoButtonVariant
    private let size: KairoButtonSize
    private let action: () -> Void

    /// Creates a labeled button with an optional leading Kubai icon.
    public init(
        _ title: String,
        icon: KairoIcon? = nil,
        variant: KairoButtonVariant = .primary,
        size: KairoButtonSize = .regular,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.accessibilityTitle = title
        self.variant = variant
        self.size = size
        self.action = action
    }

    /// Creates a 1:1 square icon-only button with an explicit VoiceOver accessibility label.
    public init(
        icon: KairoIcon,
        accessibilityLabel: String,
        variant: KairoButtonVariant = .secondary,
        size: KairoButtonSize = .regular,
        action: @escaping () -> Void
    ) {
        self.title = nil
        self.icon = icon
        self.accessibilityTitle = accessibilityLabel
        self.variant = variant
        self.size = size
        self.action = action
    }

    private var isIconOnly: Bool {
        title == nil
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: SpacingTokens.Control.iconGap) {
                if let icon {
                    KairoIconView(icon, size: size.iconSize)
                }
                if let title {
                    Text(title)
                        .lineLimit(1)
                }
            }
        }
        .buttonStyle(KairoButtonStyle(variant: variant, size: size, isIconOnly: isIconOnly))
        .accessibilityLabel(accessibilityTitle)
    }
}

#if DEBUG
#Preview("KairoButton") {
    HStack(spacing: SpacingTokens.Stack.regular) {
        KairoButton("Record", icon: .record, variant: .primary) {}
        KairoButton("Settings", icon: .settings, variant: .secondary) {}
        KairoButton(icon: .record, accessibilityLabel: "Start Recording", variant: .primary) {}
        KairoButton(icon: .x, accessibilityLabel: "Close", variant: .secondary) {}
    }
    .padding(SpacingTokens.xl)
    .background(ColorTokens.primary)
}
#endif
