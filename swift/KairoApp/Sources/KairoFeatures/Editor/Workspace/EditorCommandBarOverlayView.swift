import SwiftUI
import KairoDesignSystem

/// Centered Editor Command Bar overlay backed by `KairoCommandCatalog` and `KairoCommandRegistry`.
/// Renders without a backdrop filter and closes when clicking outside or pressing `Esc`.
public struct EditorCommandBarOverlayView: View {
    @Bindable private var model: EditorModel
    @State private var query = ""
    @State private var items: [KairoCommandBarItem] = []
    @State private var isLoading = true

    /// Row count reserved while the first batch of commands loads, matching the default suggestions.
    private static let placeholderRowCount = KairoCommandCatalog.featuredEditorCommandIDs.count

    public init(model: EditorModel) {
        self.model = model
    }

    private var isSearching: Bool {
        !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Resolves Command Bar items for the active Editor model and search query.
    @MainActor
    public static func resolvedItems(for model: EditorModel, query: String) -> [KairoCommandBarItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let rawCommands: [KairoCommand] = if trimmed.isEmpty {
            KairoCommandCatalog.featuredCommands()
        } else {
            KairoCommandRegistry.search(query: trimmed, scopes: [.editor, .global])
        }

        return rawCommands.compactMap { command in
            guard shouldInclude(command, for: model) else { return nil }
            let isActive = command.id == .playbackTogglePlay ? model.isPlaying : false
            return KairoCommandBarItem(
                id: command.id.rawValue,
                title: command.resolvedTitle(isActive: isActive),
                subtitle: command.resolvedSubtitle(isActive: isActive),
                categoryTitle: command.category.title,
                icon: command.resolvedIcon(isActive: isActive),
                shortcutDisplay: command.shortcutDisplay,
                isEnabled: isEnabled(command, for: model)
            )
        }
    }

    private static func shouldInclude(_ command: KairoCommand, for model: EditorModel) -> Bool {
        switch command.id {
        case .editorCommandBar, .editorClearSelectionOrCrop:
            return false
        case .timelineDeleteSelection:
            return !model.selection.isNone
        case .timelineAddLayout:
            return model.recording.hasCamera
        default:
            return true
        }
    }

    private static func isEnabled(_ command: KairoCommand, for model: EditorModel) -> Bool {
        switch command.id {
        case .editorUndo:
            return model.canUndo
        case .editorRedo:
            return model.canRedo
        case .timelineZoomOut:
            return model.timelineZoom > 1.01
        case .timelineZoomIn:
            return model.timelineZoom < 7.99
        default:
            return true
        }
    }

    public var body: some View {
        ZStack {
            // Transparent click-outside dismissal layer (no dimming, no backdrop filter).
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    dismiss()
                }
                .accessibilityHidden(true)

            KairoCommandBarView(
                query: $query,
                items: items,
                isLoading: isLoading,
                placeholderRowCount: Self.placeholderRowCount,
                sectionTitle: isSearching ? nil : "Suggested",
                onSelect: handleSelect,
                onDismiss: dismiss
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .task {
            await loadItemsLazily()
        }
        .onChange(of: query) { _, _ in
            guard !isLoading else { return }
            items = Self.resolvedItems(for: model, query: query)
        }
    }

    /// Lets the Command Bar shell paint for one frame, then resolves commands and shortcut labels.
    private func loadItemsLazily() async {
        try? await Task.sleep(for: .seconds(AnimationTokens.lazyContentDelay))
        guard !Task.isCancelled else { return }
        items = Self.resolvedItems(for: model, query: query)
        isLoading = false
    }

    private func handleSelect(_ item: KairoCommandBarItem) {
        guard let commandID = KairoCommandID(rawValue: item.id) else { return }
        dismiss()
        KairoCommandDispatcher.shared.dispatch(commandID, editorModel: model)
    }

    private func dismiss() {
        model.isCommandBarPresented = false
    }
}
