#if DEBUG && !KAIRO_SKIP_PREVIEWS
import SwiftUI

#Preview("KairoCommandBar — Light") {
    KairoCommandBarPreviewHarness()
        .preferredColorScheme(.light)
}

#Preview("KairoCommandBar — Dark") {
    KairoCommandBarPreviewHarness()
        .preferredColorScheme(.dark)
}

private struct KairoCommandBarPreviewHarness: View {
    @State private var query = ""

    private let sampleItems: [KairoCommandBarItem] = [
        KairoCommandBarItem(
            id: "timeline.add-zoom",
            title: "Zoom",
            subtitle: "Add zoom at playhead",
            categoryTitle: "Timeline",
            icon: .zoomIn
        ),
        KairoCommandBarItem(
            id: "timeline.split-at-playhead",
            title: "Split",
            subtitle: "Split clip at playhead",
            categoryTitle: "Timeline",
            icon: .scissors
        ),
        KairoCommandBarItem(
            id: "timeline.add-mask",
            title: "Mask",
            subtitle: "Add privacy mask at playhead",
            categoryTitle: "Timeline",
            icon: .eyeOff
        ),
        KairoCommandBarItem(
            id: "editor.export",
            title: "Export",
            subtitle: "Export video or GIF",
            categoryTitle: "Editor",
            icon: .download,
            shortcutDisplay: "⌘E"
        ),
        KairoCommandBarItem(
            id: "editor.undo",
            title: "Undo",
            subtitle: "Undo",
            categoryTitle: "Editor",
            icon: .undo2,
            shortcutDisplay: "⌘Z",
            isEnabled: false
        ),
        KairoCommandBarItem(
            id: "window.open-settings",
            title: "Open Settings",
            subtitle: "Manage general, appearance and shortcuts",
            categoryTitle: "Window",
            icon: .settings,
            shortcutDisplay: "⌘,"
        ),
    ]

    private var filteredItems: [KairoCommandBarItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return sampleItems }
        return sampleItems.filter {
            $0.title.localizedCaseInsensitiveContains(trimmed)
                || $0.subtitle.localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        ZStack {
            KairoCanvasBackground()
            KairoCommandBarView(
                query: $query,
                items: filteredItems,
                sectionTitle: query.isEmpty ? "Suggested" : nil,
                onSelect: { _ in },
                onDismiss: {}
            )
        }
        .frame(width: 720, height: 480)
    }
}
#endif
