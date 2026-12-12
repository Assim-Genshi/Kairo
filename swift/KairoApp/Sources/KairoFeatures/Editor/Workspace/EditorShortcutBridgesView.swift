import SwiftUI
import KairoDesignSystem

/// Hidden command-key shortcuts scoped to the active Editor window, sourced from
/// `KairoCommandCatalog` and `KairoShortcuts`.
///
/// The buttons stay mounted for the lifetime of the window. While the Command Bar is open every
/// bridge except the Command Bar toggle itself is disabled, so bare-key shortcuts (`Space`, arrows,
/// `Delete`, `Esc`) never steal keystrokes from the search field and no views are torn down or
/// rebuilt when the bar opens.
struct EditorShortcutBridgesView: View {
    let model: EditorModel

    private static let bridgedCommands: [KairoCommand] = KairoCommandCatalog
        .commands(inScope: .editor)
        .filter { $0.shortcutName != nil }

    var body: some View {
        let isCommandBarPresented = model.isCommandBarPresented

        Group {
            ForEach(Self.bridgedCommands) { command in
                Button("") {
                    KairoCommandDispatcher.shared.dispatch(command.id, editorModel: model)
                }
                .kairoKeyboardShortcut(for: command.shortcutName)
                .disabled(isCommandBarPresented && command.id != .editorCommandBar)
            }
        }
        .frame(width: 0, height: 0)
        .opacity(0)
        .allowsHitTesting(false)
    }
}
