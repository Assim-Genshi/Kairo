import SwiftUI

/// Single neutral command row inside `KairoCommandBarView` showing icon, title,
/// optional subtitle, and compact `KairoShortcutView` key caps without accent colors.
public struct KairoCommandBarRowView: View {
    private let item: KairoCommandBarItem
    private let isSelected: Bool
    private let cornerRadius: CGFloat
    private let onSelect: () -> Void
    private let onHoverChange: (Bool) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    public init(
        item: KairoCommandBarItem,
        isSelected: Bool,
        cornerRadius: CGFloat,
        onSelect: @escaping () -> Void,
        onHoverChange: @escaping (Bool) -> Void = { _ in }
    ) {
        self.item = item
        self.isSelected = isSelected
        self.cornerRadius = cornerRadius
        self.onSelect = onSelect
        self.onHoverChange = onHoverChange
    }

    private var showsSubtitle: Bool {
        !item.subtitle.isEmpty
            && item.subtitle.caseInsensitiveCompare(item.title) != .orderedSame
    }

    public var body: some View {
        Button {
            guard item.isEnabled else { return }
            onSelect()
        } label: {
            HStack(spacing: SpacingTokens.Stack.regular) {
                ZStack {
                    KairoIconView(item.icon, size: LayoutTokens.Controls.compactIconSize)
                        .foregroundStyle(ColorTokens.contentSecondary)
                        .opacity(isSelected ? 0.0 : 1.0)

                    KairoIconView(item.icon, size: LayoutTokens.Controls.compactIconSize)
                        .foregroundStyle(ColorTokens.contentPrimary)
                        .opacity(isSelected ? 1.0 : 0.0)
                }
                .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isSelected)

                VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
                    Text(item.title)
                        .font(TypographyTokens.controlLabelCompact)
                        .foregroundStyle(ColorTokens.contentPrimary)
                        .lineLimit(1)

                    if showsSubtitle {
                        Text(item.subtitle)
                            .font(TypographyTokens.caption)
                            .foregroundStyle(isSelected ? ColorTokens.contentSecondary : ColorTokens.contentDimmed)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: SpacingTokens.sm)

                if let categoryTitle = item.categoryTitle, !categoryTitle.isEmpty {
                    Text(categoryTitle)
                        .font(TypographyTokens.caption)
                        .foregroundStyle(ColorTokens.contentDimmed)
                        .lineLimit(1)
                }

                if let shortcutDisplay = item.shortcutDisplay, !shortcutDisplay.isEmpty {
                    KairoShortcutView(shortcutDisplay, size: .compact)
                }
            }
            .padding(.horizontal, SpacingTokens.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: LayoutTokens.Controls.regularHeight)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(ColorTokens.secondary)
                        .opacity(isSelected && item.isEnabled ? 1.0 : 0.0)

                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(ColorTokens.hoverWash)
                        .opacity(isHovered && !isSelected && item.isEnabled ? 1.0 : 0.0)
                }
                .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isSelected)
                .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
            }
            .contentShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!item.isEnabled)
        .opacity(item.isEnabled ? 1.0 : OpacityTokens.disabled)
        .kairoCursor(item.isEnabled ? .pointingHand : .arrow)
        .onHover { hovering in
            isHovered = hovering
            if item.isEnabled {
                onHoverChange(hovering)
            }
        }
    }
}
