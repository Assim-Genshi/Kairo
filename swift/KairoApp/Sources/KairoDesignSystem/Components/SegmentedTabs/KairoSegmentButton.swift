import SwiftUI

/// Individual tab item inside `KairoSegmentedTabs`, filling the container's inner height
/// with a mathematically concentric corner radius (`LayoutTokens.SegmentedTabs.itemRadius`).
/// Hover on unselected tabs only shifts text/icon color with no hover background.
struct KairoSegmentButton<Value: Hashable & Sendable>: View {
    let option: KairoSegmentOption<Value>
    let isSelected: Bool
    let size: KairoButtonSize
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
        LayoutTokens.Controls.embeddedItemHeight(for: size.height)
    }

    private var activeBorderTop: Color {
        differentiateWithoutColor ? ColorTokens.borderAccent : SolidStyleTokens.reflectionTop
    }

    private var activeBorderBottom: Color {
        differentiateWithoutColor ? ColorTokens.borderAccent : ColorTokens.borderPrimary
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
            .font(TypographyTokens.segmentLabel)
            .padding(.horizontal, isIconOnly ? 0 : size.horizontalPadding)
            .frame(
                minWidth: isIconOnly ? embeddedSide : nil,
                maxWidth: isIconOnly ? embeddedSide : nil,
                maxHeight: .infinity
            )
            .background {
                if reduceMotion {
                    RoundedRectangle(cornerRadius: LayoutTokens.SegmentedTabs.itemRadius, style: .continuous)
                        .fill(ColorTokens.primary.opacity(isSelected ? 1.0 : 0.0))
                        .kairoDepthShade(cornerRadius: LayoutTokens.SegmentedTabs.itemRadius, isVisible: isSelected)
                        .kairoReflectionBorder(
                            cornerRadius: LayoutTokens.SegmentedTabs.itemRadius,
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
                    RoundedRectangle(cornerRadius: LayoutTokens.SegmentedTabs.itemRadius, style: .continuous)
                        .fill(ColorTokens.primary)
                        .kairoDepthShade(cornerRadius: LayoutTokens.SegmentedTabs.itemRadius)
                        .kairoReflectionBorder(
                            cornerRadius: LayoutTokens.SegmentedTabs.itemRadius,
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
            .contentShape(.rect(cornerRadius: LayoutTokens.SegmentedTabs.itemRadius, style: .continuous))
        }
        .buttonStyle(KairoPressButtonStyle(isPressEnabled: !isSelected, dimsWhenDisabled: false))
        .onHover { hovering in
            isHovered = hovering
        }
        .accessibilityLabel(option.accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var segmentLabel: some View {
        HStack(spacing: SpacingTokens.Control.iconGap) {
            if let icon = option.icon {
                KairoIconView(icon, size: size.iconSize)
            }
            if let title = option.title {
                Text(title)
                    .lineLimit(1)
            }
        }
    }
}
