import AppKit
import SwiftUI

/// Asset-image chip variant backed by `KairoChipCore` (e.g. cursor skins and click effects).
/// Loads `<assetName>.(png|pdf|jpg|webp)` from `Resources/Assets/<assetFolder>/` in `KairoDesignSystem`,
/// falling back gracefully to a Kubai icon until the image asset is uploaded.
public struct KairoImageChip: View {
    private let title: String
    private let assetName: String
    private let assetFolder: String
    private let fallbackIcon: KairoIcon
    private let ratio: KairoChipRatio
    private let titlePlacement: KairoChipTitlePlacement
    private let isSelected: Bool
    private let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    public init(
        _ title: String,
        assetName: String,
        assetFolder: String,
        fallbackIcon: KairoIcon,
        ratio: KairoChipRatio = .square,
        titlePlacement: KairoChipTitlePlacement = .outside,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.assetName = assetName
        self.assetFolder = assetFolder
        self.fallbackIcon = fallbackIcon
        self.ratio = ratio
        self.titlePlacement = titlePlacement
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        let bundledImage = KairoChipAssetLoader.image(named: assetName, in: assetFolder)

        KairoChipCore(
            title: title,
            titlePlacement: titlePlacement,
            ratio: ratio,
            isSelected: isSelected,
            fillsEdgeToEdge: false,
            action: action
        ) { selected, hovered in
            if let bundledImage {
                Image(nsImage: bundledImage)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .padding(LayoutTokens.Chip.imageInset)
            } else {
                ZStack {
                    KairoIconView(fallbackIcon, size: LayoutTokens.Chip.iconSize)
                        .foregroundStyle(isEnabled ? ColorTokens.contentSecondary : ColorTokens.contentDimmed)
                        .opacity(isEnabled && (selected || hovered) ? 0.0 : 1.0)

                    KairoIconView(fallbackIcon, size: LayoutTokens.Chip.iconSize)
                        .foregroundStyle(ColorTokens.contentPrimary)
                        .opacity(isEnabled && !selected && hovered ? 1.0 : 0.0)

                    KairoIconView(fallbackIcon, size: LayoutTokens.Chip.iconSize)
                        .foregroundStyle(ColorTokens.contentPrimary)
                        .opacity(isEnabled && selected ? 1.0 : 0.0)
                }
            }
        }
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoImageChip") {
    @Previewable @State var selected = "system"

    LazyVGrid(
        columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3),
        spacing: SpacingTokens.xs
    ) {
        KairoImageChip("System", assetName: "cursor-system", assetFolder: "Cursor", fallbackIcon: .pointer, isSelected: selected == "system") {
            selected = "system"
        }
        KairoImageChip("Vector", assetName: "cursor-vector", assetFolder: "Cursor", fallbackIcon: .mousePointerClick, isSelected: selected == "vector") {
            selected = "vector"
        }
        KairoImageChip("Touch", assetName: "cursor-touch", assetFolder: "Cursor", fallbackIcon: .circleDot, isSelected: selected == "touch") {
            selected = "touch"
        }
    }
    .padding(SpacingTokens.md)
    .frame(width: LayoutTokens.Editor.sidebarContentWidth)
    .background(ColorTokens.primary)
}
#endif
