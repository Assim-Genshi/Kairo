import SwiftUI

/// Shared single-selection chip core used by all visual chip variants (`KairoMediaChip`,
/// `KairoVisualChip`, `KairoIconChip`, `KairoImageChip`, `KairoCurveChip`).
/// Renders a continuous rounded tile with a `KairoChipRatio`, an optional `.outside` title,
/// `KairoPressButtonStyle`, reflection hairline when unselected, and a `2pt` `accentPrimary`
/// border when selected (no accent background fill).
public struct KairoChipCore<Content: View>: View {
    private let title: String
    private let titlePlacement: KairoChipTitlePlacement
    private let ratio: KairoChipRatio
    private let isSelected: Bool
    private let fillsEdgeToEdge: Bool
    private let action: () -> Void
    private let content: (_ isSelected: Bool, _ isHovered: Bool) -> Content

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    public init(
        title: String,
        titlePlacement: KairoChipTitlePlacement = .outside,
        ratio: KairoChipRatio = .square,
        isSelected: Bool,
        fillsEdgeToEdge: Bool = false,
        action: @escaping () -> Void,
        @ViewBuilder content: @escaping (_ isSelected: Bool, _ isHovered: Bool) -> Content
    ) {
        self.title = title
        self.titlePlacement = titlePlacement
        self.ratio = ratio
        self.isSelected = isSelected
        self.fillsEdgeToEdge = fillsEdgeToEdge
        self.action = action
        self.content = content
    }

    public var body: some View {
        Button(action: action) {
            VStack(spacing: LayoutTokens.Chip.titleSpacing) {
                tile

                if titlePlacement == .outside {
                    outsideTitle
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(KairoPressButtonStyle(isPressEnabled: !isSelected, dimsWhenDisabled: true))
        .onHover { hovering in
            isHovered = hovering
        }
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var tile: some View {
        Color.clear
            .aspectRatio(ratio.aspectRatio, contentMode: .fit)
            .overlay {
                ZStack {
                    if !fillsEdgeToEdge {
                        ColorTokens.secondary
                        ColorTokens.secondaryHover
                            .opacity(isHovered && !isSelected && isEnabled ? 1.0 : 0.0)
                    }

                    content(isSelected, isHovered)
                }
                .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
                .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isSelected)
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
            .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isSelected)
    }

    private var outsideTitle: some View {
        ZStack {
            Text(title)
                .foregroundStyle(isEnabled ? ColorTokens.contentSecondary : ColorTokens.contentDimmed)
                .opacity(isEnabled && (isSelected || isHovered) ? 0.0 : 1.0)

            Text(title)
                .foregroundStyle(ColorTokens.contentPrimary)
                .opacity(isEnabled && !isSelected && isHovered ? 1.0 : 0.0)

            Text(title)
                .foregroundStyle(ColorTokens.contentPrimary)
                .opacity(isEnabled && isSelected ? 1.0 : 0.0)
        }
        .font(TypographyTokens.caption)
        .lineLimit(1)
        .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
        .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isSelected)
    }
}
