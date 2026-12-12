import SwiftUI

/// Primary/secondary Kairo action button with optional leading Kubai icon or 1:1 icon-only layout.
public struct KairoButton: View {
    private let title: String?
    private let icon: KairoIcon?
    private let iconPlacement: KairoButtonIconPlacement
    private let accessibilityTitle: String
    private let variant: KairoButtonVariant
    private let size: KairoButtonSize
    private let minWidth: CGFloat?
    private let tooltipCommand: (any KairoCommandDescriptor)?
    private let isCommandActive: Bool
    private let tooltipEdge: KairoTooltipEdge
    private let action: () -> Void

    /// Creates a labeled button with an optional Kubai icon (`leading` by default or `trailing`).
    public init(
        _ title: String,
        icon: KairoIcon? = nil,
        iconPlacement: KairoButtonIconPlacement = .leading,
        variant: KairoButtonVariant = .primary,
        size: KairoButtonSize = .regular,
        minWidth: CGFloat? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.iconPlacement = iconPlacement
        self.accessibilityTitle = title
        self.variant = variant
        self.size = size
        self.minWidth = minWidth
        self.tooltipCommand = nil
        self.isCommandActive = false
        self.tooltipEdge = .bottom
        self.action = action
    }

    /// Creates a 1:1 square icon-only button with an explicit VoiceOver accessibility label.
    public init(
        icon: KairoIcon,
        accessibilityLabel: String,
        variant: KairoButtonVariant = .secondary,
        size: KairoButtonSize = .regular,
        minWidth: CGFloat? = nil,
        action: @escaping () -> Void
    ) {
        self.title = nil
        self.icon = icon
        self.iconPlacement = .leading
        self.accessibilityTitle = accessibilityLabel
        self.variant = variant
        self.size = size
        self.minWidth = minWidth
        self.tooltipCommand = nil
        self.isCommandActive = false
        self.tooltipEdge = .bottom
        self.action = action
    }

    /// Creates a labeled button backed by a `KairoCommandDescriptor` (icon, title, and tooltip).
    public init(
        command: any KairoCommandDescriptor,
        isActive: Bool = false,
        titleOverride: String? = nil,
        iconPlacement: KairoButtonIconPlacement = .leading,
        variant: KairoButtonVariant = .primary,
        size: KairoButtonSize = .regular,
        minWidth: CGFloat? = nil,
        tooltipEdge: KairoTooltipEdge = .bottom,
        action: @escaping () -> Void
    ) {
        let resolvedTitle = titleOverride ?? command.resolvedTitle(isActive: isActive)
        self.title = resolvedTitle
        self.icon = command.resolvedIcon(isActive: isActive)
        self.iconPlacement = iconPlacement
        self.accessibilityTitle = command.resolvedTitle(isActive: isActive)
        self.variant = variant
        self.size = size
        self.minWidth = minWidth
        self.tooltipCommand = command
        self.isCommandActive = isActive
        self.tooltipEdge = tooltipEdge
        self.action = action
    }

    /// Creates a 1:1 square icon-only button backed by a `KairoCommandDescriptor`.
    public init(
        iconOnlyCommand command: any KairoCommandDescriptor,
        isActive: Bool = false,
        variant: KairoButtonVariant = .secondary,
        size: KairoButtonSize = .regular,
        minWidth: CGFloat? = nil,
        tooltipEdge: KairoTooltipEdge = .bottom,
        action: @escaping () -> Void
    ) {
        self.title = nil
        self.icon = command.resolvedIcon(isActive: isActive)
        self.iconPlacement = .leading
        self.accessibilityTitle = command.resolvedTitle(isActive: isActive)
        self.variant = variant
        self.size = size
        self.minWidth = minWidth
        self.tooltipCommand = command
        self.isCommandActive = isActive
        self.tooltipEdge = tooltipEdge
        self.action = action
    }

    private var isIconOnly: Bool {
        title == nil
    }

    public var body: some View {
        let button = Button(action: action) {
            HStack(spacing: SpacingTokens.Control.iconGap) {
                if let icon, iconPlacement == .leading {
                    KairoIconView(icon, size: size.iconSize)
                }
                if let title {
                    Text(title)
                        .lineLimit(1)
                }
                if let icon, iconPlacement == .trailing {
                    KairoIconView(icon, size: size.iconSize)
                }
            }
        }
        .buttonStyle(
            KairoButtonStyle(
                variant: variant,
                size: size,
                isIconOnly: isIconOnly,
                minWidth: minWidth
            )
        )
        .accessibilityLabel(accessibilityTitle)

        if let tooltipCommand {
            button.kairoTooltip(for: tooltipCommand, isActive: isCommandActive, edge: tooltipEdge)
        } else {
            button
        }
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoButton") {
    HStack(spacing: SpacingTokens.Stack.regular) {
        KairoButton("Record", icon: .record, variant: .primary) {}
        KairoButton("Continue", icon: .chevronRight, iconPlacement: .trailing, variant: .primary) {}
        KairoButton("Settings", icon: .settings, variant: .secondary) {}
        KairoButton(icon: .record, accessibilityLabel: "Start Recording", variant: .primary) {}
        KairoButton(icon: .x, accessibilityLabel: "Close", variant: .secondary) {}
    }
    .padding(SpacingTokens.xl)
    .background(ColorTokens.primary)
}
#endif
