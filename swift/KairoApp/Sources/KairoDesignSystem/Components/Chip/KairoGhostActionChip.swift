import SwiftUI

/// Neutral dashed-border action tile sized to match `KairoMediaChip` inside chip grids
/// (e.g. `"Upload image…"` at the end of the wallpaper grid).
public struct KairoGhostActionChip: View {
    private let title: String
    private let icon: KairoIcon
    private let ratio: KairoChipRatio
    private let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    public init(
        _ title: String,
        icon: KairoIcon,
        ratio: KairoChipRatio = .fourByThree,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.ratio = ratio
        self.action = action
    }

    public var body: some View {
        let cornerRadius = LayoutTokens.Chip.cornerRadius
        let dashStyle = StrokeStyle(
            lineWidth: LayoutTokens.Chip.ghostBorderWidth,
            dash: [LayoutTokens.Chip.ghostDashLength, LayoutTokens.Chip.ghostDashGap]
        )

        Button(action: action) {
            Color.clear
                .aspectRatio(ratio.aspectRatio, contentMode: .fit)
                .overlay {
                    ZStack {
                        ColorTokens.hoverWash
                            .opacity(isHovered && isEnabled ? 1.0 : 0.0)

                        VStack(spacing: SpacingTokens.xxs) {
                            KairoIconView(icon, size: LayoutTokens.Chip.ghostIconSize)

                            Text(title)
                                .font(TypographyTokens.caption)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .padding(.horizontal, SpacingTokens.xs)
                        }
                        .foregroundStyle(isEnabled ? ColorTokens.contentSecondary : ColorTokens.contentDimmed)
                        .opacity(isHovered && isEnabled ? 0.0 : 1.0)

                        VStack(spacing: SpacingTokens.xxs) {
                            KairoIconView(icon, size: LayoutTokens.Chip.ghostIconSize)

                            Text(title)
                                .font(TypographyTokens.caption)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .padding(.horizontal, SpacingTokens.xs)
                        }
                        .foregroundStyle(ColorTokens.contentPrimary)
                        .opacity(isHovered && isEnabled ? 1.0 : 0.0)
                    }
                    .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
                }
                .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
                .overlay {
                    ZStack {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(ColorTokens.borderPrimary, style: dashStyle)
                            .opacity(isHovered && isEnabled ? 0.0 : 1.0)

                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(ColorTokens.contentDimmed, style: dashStyle)
                            .opacity(isHovered && isEnabled ? 1.0 : 0.0)
                    }
                    .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
                    .allowsHitTesting(false)
                }
                .contentShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        }
        .buttonStyle(KairoPressButtonStyle(isPressEnabled: true, dimsWhenDisabled: true))
        .onHover { hovering in
            isHovered = hovering
        }
        .kairoTooltip(title)
        .accessibilityLabel(title)
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoGhostActionChip") {
    LazyVGrid(
        columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3),
        spacing: SpacingTokens.xs
    ) {
        KairoMediaChip("Sample", isSelected: false) {} media: {
            ColorTokens.secondary
        }
        KairoMediaChip("Selected", isSelected: true) {} media: {
            ColorTokens.secondaryHover
        }
        KairoGhostActionChip("Upload image…", icon: .image) {}
    }
    .padding(SpacingTokens.md)
    .frame(width: LayoutTokens.Editor.sidebarContentWidth)
    .background(ColorTokens.primary)
}
#endif
