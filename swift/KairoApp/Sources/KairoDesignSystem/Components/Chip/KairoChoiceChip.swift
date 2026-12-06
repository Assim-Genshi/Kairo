import SwiftUI

/// Compact text chip for inspector option grids, sharing the same `2pt` accent selection border
/// and `KairoPressButtonStyle` as `KairoChipCore`.
public struct KairoChoiceChip: View {
    private let title: String
    private let icon: KairoIcon?
    private let isSelected: Bool
    private let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    public init(
        _ title: String,
        icon: KairoIcon? = nil,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            ZStack {
                chipLabel
                    .foregroundStyle(isEnabled ? ColorTokens.contentSecondary : ColorTokens.contentDimmed)
                    .opacity(isEnabled && (isSelected || isHovered) ? 0.0 : 1.0)

                chipLabel
                    .foregroundStyle(ColorTokens.contentPrimary)
                    .opacity(isEnabled && (isSelected || isHovered) ? 1.0 : 0.0)
            }
            .padding(.horizontal, SpacingTokens.sm)
            .frame(minHeight: LayoutTokens.Controls.compactHeight - SpacingTokens.xs)
            .frame(maxWidth: .infinity)
            .background {
                ZStack {
                    ColorTokens.secondary
                    ColorTokens.secondaryHover.opacity(isHovered && !isSelected && isEnabled ? 1.0 : 0.0)
                }
            }
            .clipShape(.rect(cornerRadius: LayoutTokens.Chip.cornerRadius, style: .continuous))
            .kairoReflectionBorder(
                cornerRadius: LayoutTokens.Chip.cornerRadius,
                isVisible: !isSelected
            )
            .overlay {
                RoundedRectangle(cornerRadius: LayoutTokens.Chip.cornerRadius, style: .continuous)
                    .strokeBorder(
                        ColorTokens.accentPrimary,
                        lineWidth: LayoutTokens.Chip.selectedBorderWidth
                    )
                    .opacity(isSelected ? 1.0 : 0.0)
                    .allowsHitTesting(false)
            }
            .contentShape(.rect(cornerRadius: LayoutTokens.Chip.cornerRadius, style: .continuous))
        }
        .buttonStyle(KairoPressButtonStyle(isPressEnabled: !isSelected, dimsWhenDisabled: true))
        .onHover { hovering in
            isHovered = hovering
        }
        .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isSelected)
        .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var chipLabel: some View {
        HStack(spacing: SpacingTokens.xs) {
            if let icon {
                KairoIconView(icon, size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs)
            }
            Text(title)
                .font(TypographyTokens.inspectorLabel)
                .lineLimit(1)
        }
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoChoiceChip") {
    @Previewable @State var selected = "Medium"

    HStack(spacing: SpacingTokens.xs) {
        KairoChoiceChip("Small", isSelected: selected == "Small") { selected = "Small" }
        KairoChoiceChip("Medium", isSelected: selected == "Medium") { selected = "Medium" }
        KairoChoiceChip("Large", isSelected: selected == "Large") { selected = "Large" }
    }
    .padding(SpacingTokens.md)
    .frame(width: LayoutTokens.Editor.sidebarContentWidth)
    .background(ColorTokens.primary)
}
#endif
