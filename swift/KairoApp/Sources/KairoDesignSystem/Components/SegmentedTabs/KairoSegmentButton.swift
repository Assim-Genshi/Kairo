import SwiftUI

/// Individual tab button rendered inside `KairoSegmentedTabs`.
struct KairoSegmentButton<Value: Hashable & Sendable>: View {
    let option: KairoSegmentOption<Value>
    let isSelected: Bool
    let size: KairoButtonSize
    let namespace: Namespace.ID
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @State private var isHovered = false

    private var isIconOnly: Bool {
        option.title == nil
    }

    private var foregroundColor: Color {
        if isSelected {
            return ColorTokens.contentPrimary
        }
        return isHovered ? ColorTokens.contentPrimary : ColorTokens.contentSecondary
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: SpacingTokens.iconGap) {
                if let icon = option.icon {
                    KairoIconView(icon, size: size.iconSize)
                }
                if let title = option.title {
                    Text(title)
                        .lineLimit(1)
                }
            }
            .font(TypographyTokens.segmentLabel)
            .foregroundStyle(foregroundColor)
            .frame(
                minWidth: isIconOnly ? size.height : nil,
                minHeight: size.height,
                maxHeight: size.height
            )
            .padding(.horizontal, isIconOnly ? 0 : size.horizontalPadding)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: RadiusTokens.segmentItem)
                        .fill(ColorTokens.primary)
                        .overlay {
                            RoundedRectangle(cornerRadius: RadiusTokens.segmentItem)
                                .strokeBorder(
                                    differentiateWithoutColor ? ColorTokens.accentBorder : ColorTokens.borderSubtle,
                                    lineWidth: SizeTokens.borderWidth
                                )
                        }
                        .matchedGeometryEffect(
                            id: "kairo-segment-indicator",
                            in: namespace,
                            isSource: true
                        )
                } else if isHovered {
                    RoundedRectangle(cornerRadius: RadiusTokens.segmentItem)
                        .fill(ColorTokens.hoverWash)
                }
            }
            .contentShape(.rect(cornerRadius: RadiusTokens.segmentItem))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
        .animation(reduceMotion ? nil : MotionTokens.quickEase, value: isHovered)
        .accessibilityLabel(option.accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
