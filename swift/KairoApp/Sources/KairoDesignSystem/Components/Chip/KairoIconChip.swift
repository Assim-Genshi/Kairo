import SwiftUI

/// Icon-only chip variant backed by `KairoChipCore` (e.g. device frames).
/// Defaults to `.square` (1:1) ratio with `.outside` title below the tile.
public struct KairoIconChip: View {
    private let title: String
    private let icon: KairoIcon
    private let variant: KairoIconVariant?
    private let ratio: KairoChipRatio
    private let titlePlacement: KairoChipTitlePlacement
    private let isSelected: Bool
    private let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    public init(
        _ title: String,
        icon: KairoIcon,
        variant: KairoIconVariant? = nil,
        ratio: KairoChipRatio = .square,
        titlePlacement: KairoChipTitlePlacement = .outside,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.variant = variant
        self.ratio = ratio
        self.titlePlacement = titlePlacement
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        KairoChipCore(
            title: title,
            titlePlacement: titlePlacement,
            ratio: ratio,
            isSelected: isSelected,
            fillsEdgeToEdge: false,
            action: action
        ) { selected, hovered in
            ZStack {
                KairoIconView(icon, size: LayoutTokens.Chip.iconSize, variant: variant)
                    .foregroundStyle(isEnabled ? ColorTokens.contentSecondary : ColorTokens.contentDimmed)
                    .opacity(isEnabled && (selected || hovered) ? 0.0 : 1.0)

                KairoIconView(icon, size: LayoutTokens.Chip.iconSize, variant: variant)
                    .foregroundStyle(ColorTokens.contentPrimary)
                    .opacity(isEnabled && !selected && hovered ? 1.0 : 0.0)

                KairoIconView(icon, size: LayoutTokens.Chip.iconSize, variant: variant)
                    .foregroundStyle(ColorTokens.contentPrimary)
                    .opacity(isEnabled && selected ? 1.0 : 0.0)
            }
        }
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoIconChip") {
    @Previewable @State var selected = "Laptop"

    LazyVGrid(
        columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 4),
        spacing: SpacingTokens.xs
    ) {
        KairoIconChip("None", icon: .ban, isSelected: selected == "None") { selected = "None" }
        KairoIconChip("Laptop", icon: .laptop, isSelected: selected == "Laptop") { selected = "Laptop" }
        KairoIconChip("Phone", icon: .smartphone, isSelected: selected == "Phone") { selected = "Phone" }
        KairoIconChip("Tablet", icon: .tablet, isSelected: selected == "Tablet") { selected = "Tablet" }
    }
    .padding(SpacingTokens.md)
    .frame(width: LayoutTokens.Editor.sidebarContentWidth)
    .background(ColorTokens.primary)
}
#endif
