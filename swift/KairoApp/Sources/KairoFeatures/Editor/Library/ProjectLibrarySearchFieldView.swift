import SwiftUI
import KairoDesignSystem

/// Centered Library title-bar search pill matching `KairoMenuPill`'s surface, height,
/// continuous radius, reflection border, shadow, and translucent behavior.
public struct ProjectLibrarySearchFieldView: View {
    @Binding private var query: String
    private let totalCount: Int

    @Environment(\.kairoIsTranslucent) private var isTranslucent
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var isFocused: Bool
    @State private var isHovered = false

    public init(query: Binding<String>, totalCount: Int) {
        self._query = query
        self.totalCount = totalCount
    }

    private var placeholderText: String {
        if totalCount == 0 {
            return "Search recordings…"
        }
        return "Search \(totalCount) recording\(totalCount == 1 ? "" : "s")…"
    }

    public var body: some View {
        let cornerRadius = LayoutTokens.HintPill.cornerRadius

        HStack(spacing: SpacingTokens.Stack.tight) {
            ZStack {
                KairoIconView(.search, size: LayoutTokens.HintPill.iconSize)
                    .foregroundStyle(ColorTokens.contentSecondary)
                    .opacity(isHovered || isFocused ? 0.0 : 1.0)

                KairoIconView(.search, size: LayoutTokens.HintPill.iconSize)
                    .foregroundStyle(ColorTokens.contentPrimary)
                    .opacity(isHovered || isFocused ? 1.0 : 0.0)
            }
            .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered || isFocused)

            TextField(placeholderText, text: $query)
                .textFieldStyle(.plain)
                .font(TypographyTokens.controlLabelCompact)
                .foregroundStyle(ColorTokens.contentPrimary)
                .focused($isFocused)

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    KairoIconView(.x, size: LayoutTokens.HintPill.chevronSize)
                        .foregroundStyle(ColorTokens.contentSecondary)
                }
                .buttonStyle(.plain)
                .kairoCursor(.pointingHand)
                .accessibilityLabel("Clear Search")
            }
        }
        .padding(.horizontal, LayoutTokens.HintPill.horizontalPadding)
        .frame(height: LayoutTokens.Controls.compactHeight)
        .background {
            ZStack {
                if isTranslucent {
                    VisualEffectBackground(cornerRadius: cornerRadius)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }

                ColorTokens.primary
                    .opacity(isTranslucent ? TranslucentStyleTokens.tintValue : 1.0)

                ColorTokens.hoverWash
                    .opacity(isHovered && !isFocused ? 1.0 : 0.0)
            }
            .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isTranslucent)
            .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
        }
        .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        .kairoDepthShade(cornerRadius: cornerRadius)
        .kairoReflectionBorder(
            cornerRadius: cornerRadius,
            top: SolidStyleTokens.reflectionTop,
            bottom: isFocused ? ColorTokens.borderAccent : ColorTokens.borderPrimary
        )
        .shadow(
            color: ColorTokens.shadowControl,
            radius: ShadowTokens.controlBlur,
            y: ShadowTokens.controlOffsetY
        )
        .contentShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        .onHover { hovering in
            isHovered = hovering
        }
        .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isFocused)
    }
}
