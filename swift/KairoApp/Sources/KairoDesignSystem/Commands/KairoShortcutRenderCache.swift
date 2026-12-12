import AppKit
import KeyboardShortcuts

/// Memoizes the expensive keyboard-layout lookups (`TISCopyCurrentASCIICapableKeyboardLayoutInputSource`
/// + `UCKeyTranslate`) that `KeyboardShortcuts` performs every time a shortcut is rendered.
///
/// Rows, tooltips, menus, and shortcut bridges all render the same few shortcuts repeatedly, so
/// resolving each distinct shortcut once keeps the main thread free. Entries are dropped whenever
/// the active keyboard layout changes.
@MainActor
enum KairoShortcutRenderCache {
    struct Entry {
        /// Presentable label such as `"⌘Z"`.
        let description: String

        /// `NSMenuItem`-style key equivalent for the shortcut's key, if it has one.
        let menuKeyEquivalent: String?
    }

    private static var entries: [KeyboardShortcuts.Shortcut: Entry] = [:]

    private static let layoutObserver: NSObjectProtocol = NotificationCenter.default.addObserver(
        forName: NSTextInputContext.keyboardSelectionDidChangeNotification,
        object: nil,
        queue: .main
    ) { _ in
        Task { @MainActor in
            entries.removeAll()
        }
    }

    static func entry(for shortcut: KeyboardShortcuts.Shortcut) -> Entry {
        _ = layoutObserver

        if let cached = entries[shortcut] {
            return cached
        }

        let entry = Entry(
            description: shortcut.description,
            menuKeyEquivalent: shortcut.nsMenuItemKeyEquivalent
        )
        entries[shortcut] = entry
        return entry
    }
}
