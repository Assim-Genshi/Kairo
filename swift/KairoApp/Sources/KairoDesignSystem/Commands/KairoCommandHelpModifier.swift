import KeyboardShortcuts
import SwiftUI

/// Attaches a custom `KairoTooltipView` (with live `KairoShortcutView` keycaps)
/// backed by a `KairoCommandDescriptor`.
@MainActor
private struct KairoCommandHelpModifier: ViewModifier {
    let command: any KairoCommandDescriptor
    let isActive: Bool
    let edge: KairoTooltipEdge

    @State private var shortcutRevision = 0

    func body(content: Content) -> some View {
        let _ = shortcutRevision
        let presentation = command.presentation(isActive: isActive)
        let label = presentation.subtitle.isEmpty ? presentation.title : presentation.subtitle

        content
            .kairoTooltip(label, shortcut: presentation.shortcutDisplay, edge: edge)
            .onReceive(NotificationCenter.default.publisher(for: Self.shortcutDidChangeNotification)) { notification in
                guard let name = command.shortcutName,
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
    /// Applies a `KairoTooltipView` sourced from a `KairoCommandDescriptor` (with live shortcut keycaps).
    public func kairoTooltip(
        for command: any KairoCommandDescriptor,
        isActive: Bool = false,
        edge: KairoTooltipEdge = .bottom
    ) -> some View {
        modifier(KairoCommandHelpModifier(command: command, isActive: isActive, edge: edge))
    }
}
