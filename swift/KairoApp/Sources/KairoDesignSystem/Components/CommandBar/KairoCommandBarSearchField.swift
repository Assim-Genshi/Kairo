import SwiftUI

/// Neutral search input header for `KairoCommandBarView` using existing design tokens.
public struct KairoCommandBarSearchField: View {
    @Binding private var query: String
    private let placeholder: String
    private let isFocused: FocusState<Bool>.Binding
    private let onSubmit: () -> Void
    private let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isClearHovered = false

    public init(
        query: Binding<String>,
        placeholder: String = "Search commands…",
        isFocused: FocusState<Bool>.Binding,
        onSubmit: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self._query = query
        self.placeholder = placeholder
        self.isFocused = isFocused
        self.onSubmit = onSubmit
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: SpacingTokens.Stack.tight) {
            KairoIconView(.search, size: LayoutTokens.Controls.compactIconSize)
                .foregroundStyle(ColorTokens.contentSecondary)

            TextField(placeholder, text: $query)
                .textFieldStyle(.plain)
                .font(TypographyTokens.controlLabel)
                .foregroundStyle(ColorTokens.contentPrimary)
                .focused(isFocused)
                .onSubmit(onSubmit)

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    ZStack {
                        KairoIconView(.x, size: LayoutTokens.HintPill.chevronSize)
                            .foregroundStyle(ColorTokens.contentSecondary)
                            .opacity(isClearHovered ? 0.0 : 1.0)

                        KairoIconView(.x, size: LayoutTokens.HintPill.chevronSize)
                            .foregroundStyle(ColorTokens.contentPrimary)
                            .opacity(isClearHovered ? 1.0 : 0.0)
                    }
                    .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isClearHovered)
                }
                .buttonStyle(.plain)
                .kairoCursor(.pointingHand)
                .onHover { hovering in
                    isClearHovered = hovering
                }
                .accessibilityLabel("Clear Search")
            }

            Button(action: onDismiss) {
                KairoShortcutView("Esc", size: .compact)
            }
            .buttonStyle(.plain)
            .kairoCursor(.pointingHand)
            .accessibilityLabel("Close Command Bar")
        }
        .padding(.horizontal, SpacingTokens.lg)
        .frame(height: LayoutTokens.Controls.regularHeight + SpacingTokens.xs)
    }
}
