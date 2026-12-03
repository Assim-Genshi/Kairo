import KeyboardShortcuts
import SwiftUI

/// Binds a local SwiftUI `.keyboardShortcut(...)` driven by a `KeyboardShortcuts.Name`
/// and refreshes automatically if the user customizes that shortcut.
@MainActor
private struct KairoKeyboardShortcutModifier: ViewModifier {
    let name: KeyboardShortcuts.Name?
    @State private var shortcutRevision = 0

    func body(content: Content) -> some View {
        let _ = shortcutRevision
        let swiftUIShortcut = name?.shortcut?.swiftUIKeyboardShortcut

        Group {
            if let swiftUIShortcut {
                content.keyboardShortcut(swiftUIShortcut)
            } else {
                content
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Self.shortcutDidChangeNotification)) { notification in
            guard let name,
                  notification.userInfo?["name"] as? KeyboardShortcuts.Name == name
            else {
                return
            }
            shortcutRevision &+= 1
        }
    }

    private static let shortcutDidChangeNotification = Notification.Name("KeyboardShortcuts_shortcutByNameDidChange")
}

extension View {
    /// Applies a local SwiftUI keyboard shortcut from a `KeyboardShortcuts.Name` single source of truth.
    public func kairoKeyboardShortcut(for name: KeyboardShortcuts.Name?) -> some View {
        modifier(KairoKeyboardShortcutModifier(name: name))
    }
}
