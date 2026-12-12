import SwiftUI

/// Neutral floating Command Bar surface with live search, keyboard navigation,
/// and compact shortcut badges. Uses only existing tokens and neutral color roles
/// (no accent color, no backdrop filter).
public struct KairoCommandBarView: View {
    @Binding private var query: String
    private let items: [KairoCommandBarItem]
    private let isLoading: Bool
    private let placeholderRowCount: Int
    private let sectionTitle: String?
    private let placeholder: String
    private let onSelect: (KairoCommandBarItem) -> Void
    private let onDismiss: () -> Void

    @FocusState private var isSearchFocused: Bool
    @State private var selectedItemID: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var outerRadius: CGFloat {
        RadiusTokens.floatingPanel
    }

    private var listInset: CGFloat {
        SpacingTokens.sm
    }

    private var rowCornerRadius: CGFloat {
        RadiusTokens.concentricInner(outer: outerRadius, padding: listInset)
    }

    private var maxListHeight: CGFloat {
        LayoutTokens.Controls.regularHeight * 7
    }

    private var showsSectionHeader: Bool {
        if let sectionTitle, !sectionTitle.isEmpty {
            return true
        }
        return false
    }

    private var sectionHeaderHeight: CGFloat {
        showsSectionHeader
            ? TypographyTokens.monoSmallSize + SpacingTokens.xs + SpacingTokens.sm
            : 0
    }

    private var resolvedListHeight: CGFloat {
        listHeight(forRowCount: items.count)
    }

    /// Height reserved for the list while content is still loading, so the surface never jumps.
    private var placeholderListHeight: CGFloat {
        listHeight(forRowCount: placeholderRowCount)
    }

    private func listHeight(forRowCount rowCount: Int) -> CGFloat {
        guard rowCount > 0 else { return 0 }
        let rowsHeight = CGFloat(rowCount) * LayoutTokens.Controls.regularHeight
        let gapsHeight = CGFloat(max(0, rowCount - 1)) * SpacingTokens.xxs
        let contentHeight = rowsHeight + gapsHeight + sectionHeaderHeight + (listInset * 2)
        return min(maxListHeight, contentHeight)
    }

    public init(
        query: Binding<String>,
        items: [KairoCommandBarItem],
        isLoading: Bool = false,
        placeholderRowCount: Int = 0,
        sectionTitle: String? = nil,
        placeholder: String = "Search commands…",
        onSelect: @escaping (KairoCommandBarItem) -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self._query = query
        self.items = items
        self.isLoading = isLoading
        self.placeholderRowCount = placeholderRowCount
        self.sectionTitle = sectionTitle
        self.placeholder = placeholder
        self.onSelect = onSelect
        self.onDismiss = onDismiss
    }

    private var enabledItems: [KairoCommandBarItem] {
        items.filter(\.isEnabled)
    }

    private var resolvedSelectedID: String? {
        if let selectedItemID, enabledItems.contains(where: { $0.id == selectedItemID }) {
            return selectedItemID
        }
        return enabledItems.first?.id
    }

    public var body: some View {
        VStack(spacing: 0) {
            KairoCommandBarSearchField(
                query: $query,
                placeholder: placeholder,
                isFocused: $isSearchFocused,
                onSubmit: executeSelectedItem,
                onDismiss: onDismiss
            )

            Rectangle()
                .fill(ColorTokens.borderPrimary)
                .frame(height: BorderTokens.hairlineBorder)

            if isLoading {
                Color.clear
                    .frame(height: placeholderListHeight)
                    .accessibilityHidden(true)
            } else if items.isEmpty {
                emptyState
            } else {
                commandList
            }
        }
        .frame(width: LayoutTokens.SettingsPanel.contentWidth)
        .background(ColorTokens.primary)
        .clipShape(.rect(cornerRadius: outerRadius, style: .continuous))
        .kairoReflectionBorder(cornerRadius: outerRadius)
        .shadow(
            color: ColorTokens.shadowFloatingPanel,
            radius: ShadowTokens.floatingPanelBlur,
            y: ShadowTokens.floatingPanelOffsetY
        )
        .onAppear {
            syncSelectionToFirstEnabled()
            isSearchFocused = true
            DispatchQueue.main.async {
                isSearchFocused = true
            }
        }
        .onChange(of: items) { _, _ in
            syncSelectionIfNeeded()
        }
        .onKeyPress(.downArrow) {
            moveSelection(delta: 1)
            return .handled
        }
        .onKeyPress(.upArrow) {
            moveSelection(delta: -1)
            return .handled
        }
        .onKeyPress(.escape) {
            onDismiss()
            return .handled
        }
        .onExitCommand(perform: onDismiss)
    }

    private var commandList: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: SpacingTokens.xxs) {
                    if let sectionTitle, !sectionTitle.isEmpty {
                        Text(sectionTitle)
                            .font(TypographyTokens.monoSmall)
                            .foregroundStyle(ColorTokens.contentDimmed)
                            .textCase(.uppercase)
                            .padding(.horizontal, SpacingTokens.md)
                            .padding(.top, SpacingTokens.xs)
                            .padding(.bottom, SpacingTokens.xxs)
                    }

                    ForEach(items) { item in
                        KairoCommandBarRowView(
                            item: item,
                            isSelected: item.id == resolvedSelectedID,
                            cornerRadius: rowCornerRadius,
                            onSelect: {
                                onSelect(item)
                            },
                            onHoverChange: { hovering in
                                if hovering {
                                    selectedItemID = item.id
                                }
                            }
                        )
                        .id(item.id)
                    }
                }
                .padding(listInset)
            }
            .frame(height: resolvedListHeight)
            .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: items.count)
            .onChange(of: selectedItemID) { _, nextID in
                guard let nextID else { return }
                proxy.scrollTo(nextID)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: SpacingTokens.sm) {
            KairoIconView(.search, size: LayoutTokens.Controls.regularIconSize)
                .foregroundStyle(ColorTokens.contentDimmed)

            Text("No matching commands")
                .font(TypographyTokens.controlLabelCompact)
                .foregroundStyle(ColorTokens.contentDimmed)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, SpacingTokens.xl)
    }

    private func syncSelectionToFirstEnabled() {
        selectedItemID = enabledItems.first?.id
    }

    private func syncSelectionIfNeeded() {
        if let current = selectedItemID, enabledItems.contains(where: { $0.id == current }) {
            return
        }
        selectedItemID = enabledItems.first?.id
    }

    private func moveSelection(delta: Int) {
        let candidates = enabledItems
        guard !candidates.isEmpty else { return }

        if let currentID = resolvedSelectedID,
           let currentIndex = candidates.firstIndex(where: { $0.id == currentID }) {
            let nextIndex = (currentIndex + delta + candidates.count) % candidates.count
            selectedItemID = candidates[nextIndex].id
        } else {
            selectedItemID = candidates.first?.id
        }
    }

    private func executeSelectedItem() {
        guard let id = resolvedSelectedID,
              let item = enabledItems.first(where: { $0.id == id })
        else {
            return
        }
        onSelect(item)
    }
}
