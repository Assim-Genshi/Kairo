import SwiftUI
import KairoDesignSystem

/// Vertical icon-and-label tab rail switching between the 7 Editor style inspector tabs
/// using `KairoSegmentedTabs` in its `.bare`, `.vertical` configuration inside the unified sidebar island.
public struct EditorSidebarRailView: View {
    @Binding private var activeTab: EditorSidebarTab
    private let hasSelection: Bool
    private let onSelectTab: (EditorSidebarTab) -> Void

    private static let tabOptions: [KairoSegmentOption<EditorSidebarTab>] = EditorSidebarTab.allCases.map { tab in
        KairoSegmentOption(value: tab, title: tab.title, icon: tab.icon)
    }

    public init(
        activeTab: Binding<EditorSidebarTab>,
        hasSelection: Bool,
        onSelectTab: @escaping (EditorSidebarTab) -> Void
    ) {
        self._activeTab = activeTab
        self.hasSelection = hasSelection
        self.onSelectTab = onSelectTab
    }

    public var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            KairoSegmentedTabs(
                selection: Binding(
                    get: { activeTab },
                    set: { onSelectTab($0) }
                ),
                options: Self.tabOptions,
                variant: .bare,
                axis: .vertical,
                isSelectionActive: !hasSelection,
                onReselect: { tab in
                    onSelectTab(tab)
                }
            )
            .padding(LayoutTokens.FloatingPanel.railPadding)
        }
        .frame(width: LayoutTokens.Editor.sidebarRailWidth)
        .frame(maxHeight: .infinity)
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("EditorSidebarRailView") {
    @Previewable @State var activeTab: EditorSidebarTab = .canvas

    EditorSidebarRailView(
        activeTab: $activeTab,
        hasSelection: false,
        onSelectTab: { activeTab = $0 }
    )
    .kairoFloatingPanel()
    .padding(LayoutTokens.FloatingPanel.outerPadding)
    .frame(height: 520)
    .background(ColorTokens.editorStageBackground)
}
#endif
