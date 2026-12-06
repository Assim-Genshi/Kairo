import SwiftUI

/// Custom-drawable chip variant backed by `KairoChipCore` (e.g. aspect-ratio preview boxes).
/// Defaults to `.square` (1:1) ratio with `.outside` title below the tile.
public struct KairoVisualChip<Content: View>: View {
    private let title: String
    private let ratio: KairoChipRatio
    private let titlePlacement: KairoChipTitlePlacement
    private let isSelected: Bool
    private let action: () -> Void
    private let content: (_ isSelected: Bool, _ isHovered: Bool) -> Content

    public init(
        _ title: String,
        ratio: KairoChipRatio = .square,
        titlePlacement: KairoChipTitlePlacement = .outside,
        isSelected: Bool,
        action: @escaping () -> Void,
        @ViewBuilder content: @escaping (_ isSelected: Bool, _ isHovered: Bool) -> Content
    ) {
        self.title = title
        self.ratio = ratio
        self.titlePlacement = titlePlacement
        self.isSelected = isSelected
        self.action = action
        self.content = content
    }

    public var body: some View {
        KairoChipCore(
            title: title,
            titlePlacement: titlePlacement,
            ratio: ratio,
            isSelected: isSelected,
            fillsEdgeToEdge: false,
            action: action,
            content: content
        )
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoVisualChip") {
    @Previewable @State var selected = "16:9"

    LazyVGrid(
        columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 4),
        spacing: SpacingTokens.xs
    ) {
        ForEach([("16:9", 16.0 / 9.0), ("1:1", 1.0), ("4:3", 4.0 / 3.0), ("9:16", 9.0 / 16.0)], id: \.0) { label, ratio in
            KairoVisualChip(label, isSelected: selected == label) {
                selected = label
            } content: { _, _ in
                GeometryReader { proxy in
                    let maxSide = max(8, min(proxy.size.width, proxy.size.height) - (LayoutTokens.Chip.aspectBoxInset * 2))
                    let width = ratio >= 1 ? maxSide : maxSide * ratio
                    let height = ratio >= 1 ? maxSide / ratio : maxSide

                    RoundedRectangle(cornerRadius: LayoutTokens.Chip.aspectBoxCornerRadius, style: .continuous)
                        .fill(ColorTokens.primary)
                        .kairoDepthShade(cornerRadius: LayoutTokens.Chip.aspectBoxCornerRadius)
                        .kairoReflectionBorder(cornerRadius: LayoutTokens.Chip.aspectBoxCornerRadius)
                        .shadow(
                            color: ColorTokens.shadowControl,
                            radius: ShadowTokens.controlBlur,
                            y: ShadowTokens.controlOffsetY
                        )
                        .frame(width: width, height: height)
                        .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                }
            }
        }
    }
    .padding(SpacingTokens.md)
    .frame(width: LayoutTokens.Editor.sidebarContentWidth)
    .background(ColorTokens.primary)
}
#endif
