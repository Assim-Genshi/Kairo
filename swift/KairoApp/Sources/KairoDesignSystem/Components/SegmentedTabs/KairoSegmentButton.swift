import SwiftUI

/// Individual tab item inside `KairoSegmentedTabs`, supporting `.contained` / `.bare` variants
/// and `.horizontal` / `.vertical` axes.
/// Hover on unselected tabs only shifts text/icon color with no hover background.
struct KairoSegmentButton<Value: Hashable & Sendable>: View {
    let option: KairoSegmentOption<Value>
    let isSelected: Bool
    let size: KairoButtonSize
    let variant: KairoSegmentedTabsVariant
    let axis: KairoSegmentedTabsAxis
    let namespace: Namespace.ID
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @State private var isHovered = false

    private var isIconOnly: Bool {
        option.title == nil
    }

    private var embeddedSide: CGFloat {
        switch variant {
        case .contained:
            LayoutTokens.Controls.embeddedItemHeight(for: size.height)
        case .bare:
            size.height
        }
    }

    private var itemRadius: CGFloat {
        switch variant {
        case .contained:
            LayoutTokens.SegmentedTabs.itemRadius
        case .bare:
            RadiusTokens.control
        }
    }

    private var activeBorderTop: Color {
        differentiateWithoutColor ? ColorTokens.borderAccent : SolidStyleTokens.reflectionTop
    }

    private var activeBorderBottom: Color {
        differentiateWithoutColor ? ColorTokens.borderAccent : SolidStyleTokens.reflectionBottom
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                segmentLabel
                    .foregroundStyle(isEnabled ? ColorTokens.contentSecondary : ColorTokens.contentDimmed)
                    .opacity(isEnabled && (isSelected || isHovered) ? 0.0 : 1.0)
                    .animation(reduceMotion ? nil : AnimationTokens.tabSelection, value: isSelected)
                    .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)

                segmentLabel
                    .foregroundStyle(ColorTokens.contentPrimary)
                    .opacity(isEnabled && !isSelected && isHovered ? 1.0 : 0.0)
                    .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
                    .animation(reduceMotion ? nil : AnimationTokens.tabSelection, value: isSelected)

                segmentLabel
                    .foregroundStyle(ColorTokens.contentPrimary)
                    .opacity(isEnabled && isSelected ? 1.0 : 0.0)
                    .animation(reduceMotion ? nil : AnimationTokens.tabSelection, value: isSelected)
            }
            .modifier(SegmentItemFrameModifier(
                axis: axis,
                isIconOnly: isIconOnly,
                embeddedSide: embeddedSide,
                horizontalPadding: size.horizontalPadding
            ))
            .background {
                if reduceMotion {
                    RoundedRectangle(cornerRadius: itemRadius, style: .continuous)
                        .fill(ColorTokens.primary.opacity(isSelected ? 1.0 : 0.0))
                        .kairoDepthShade(cornerRadius: itemRadius, isVisible: isSelected)
                        .kairoReflectionBorder(
                            cornerRadius: itemRadius,
                            top: activeBorderTop,
                            bottom: activeBorderBottom,
                            isVisible: isSelected
                        )
                        .shadow(
                            color: ColorTokens.shadowControl.opacity(isSelected ? 1.0 : 0.0),
                            radius: ShadowTokens.controlBlur,
                            y: ShadowTokens.controlOffsetY
                        )
                } else if isSelected {
                    RoundedRectangle(cornerRadius: itemRadius, style: .continuous)
                        .fill(ColorTokens.primary)
                        .kairoDepthShade(cornerRadius: itemRadius)
                        .kairoReflectionBorder(
                            cornerRadius: itemRadius,
                            top: activeBorderTop,
                            bottom: activeBorderBottom
                        )
                        .shadow(
                            color: ColorTokens.shadowControl,
                            radius: ShadowTokens.controlBlur,
                            y: ShadowTokens.controlOffsetY
                        )
                        .matchedGeometryEffect(
                            id: "kairo-segment-indicator",
                            in: namespace,
                            isSource: true
                        )
                }
            }
            .contentShape(.rect(cornerRadius: itemRadius, style: .continuous))
        }
        .buttonStyle(KairoPressButtonStyle(isPressEnabled: !isSelected, dimsWhenDisabled: false))
        .onHover { hovering in
            isHovered = hovering
        }
        .kairoTooltip(option.accessibilityLabel)
        .accessibilityLabel(option.accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var segmentLabel: some View {
        switch axis {
        case .horizontal:
            HStack(spacing: SpacingTokens.Control.iconGap) {
                if let icon = option.icon {
                    KairoIconView(icon, size: size.iconSize)
                }
                if let title = option.title {
                    Text(title)
                        .lineLimit(1)
                }
            }
            .font(TypographyTokens.segmentLabel)

        case .vertical:
            VStack(spacing: LayoutTokens.SegmentedTabs.verticalLabelSpacing) {
                if let icon = option.icon {
                    KairoIconView(icon, size: LayoutTokens.SegmentedTabs.verticalIconSize)
                }
                if let title = option.title {
                    Text(title)
                        .lineLimit(1)
                }
            }
            .font(TypographyTokens.verticalSegmentLabel)
        }
    }
}

private struct SegmentItemFrameModifier: ViewModifier {
    let axis: KairoSegmentedTabsAxis
    let isIconOnly: Bool
    let embeddedSide: CGFloat
    let horizontalPadding: CGFloat

    func body(content: Content) -> some View {
        switch axis {
        case .horizontal:
            content
                .padding(.horizontal, isIconOnly ? 0 : horizontalPadding)
                .frame(
                    minWidth: isIconOnly ? embeddedSide : nil,
                    maxWidth: isIconOnly ? embeddedSide : nil,
                    maxHeight: .infinity
                )
        case .vertical:
            content
                .padding(.horizontal, LayoutTokens.SegmentedTabs.verticalItemPaddingHorizontal)
                .padding(.vertical, LayoutTokens.SegmentedTabs.verticalItemPaddingVertical)
                .frame(maxWidth: .infinity)
        }
    }
}
