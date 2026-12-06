import SwiftUI

/// Edge-to-edge media chip variant backed by `KairoChipCore` for wallpapers, gradients,
/// and solid color swatches. Defaults to `.fourByThree` ratio with `.noTitle`.
public struct KairoMediaChip<Media: View>: View {
    private let title: String
    private let titlePlacement: KairoChipTitlePlacement
    private let ratio: KairoChipRatio
    private let isSelected: Bool
    private let action: () -> Void
    private let media: () -> Media

    public init(
        _ title: String,
        ratio: KairoChipRatio = .fourByThree,
        titlePlacement: KairoChipTitlePlacement = .noTitle,
        isSelected: Bool,
        action: @escaping () -> Void,
        @ViewBuilder media: @escaping () -> Media
    ) {
        self.title = title
        self.ratio = ratio
        self.titlePlacement = titlePlacement
        self.isSelected = isSelected
        self.action = action
        self.media = media
    }

    public var body: some View {
        KairoChipCore(
            title: title,
            titlePlacement: titlePlacement,
            ratio: ratio,
            isSelected: isSelected,
            fillsEdgeToEdge: true,
            action: action
        ) { _, _ in
            media()
        }
        .kairoTooltip(title)
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoMediaChip") {
    @Previewable @State var selected = 0

    LazyVGrid(
        columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3),
        spacing: SpacingTokens.xs
    ) {
        KairoMediaChip("Sunset", isSelected: selected == 0) {
            selected = 0
        } media: {
            LinearGradient(colors: [ColorTokens.accentPrimary, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
        }

        KairoMediaChip("Ocean", isSelected: selected == 1) {
            selected = 1
        } media: {
            LinearGradient(colors: [.blue, .teal], startPoint: .topLeading, endPoint: .bottomTrailing)
        }

        KairoMediaChip("Graphite", isSelected: selected == 2) {
            selected = 2
        } media: {
            ColorTokens.primary
        }
    }
    .padding(SpacingTokens.md)
    .frame(width: LayoutTokens.Editor.sidebarContentWidth)
    .background(ColorTokens.primary)
}
#endif
