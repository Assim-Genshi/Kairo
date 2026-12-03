import KeyboardShortcuts
import SwiftUI

/// Renders a keyboard shortcut as individual tactile key caps, one per key.
///
/// The component is standalone and can be used in inspector rows, command bars,
/// menus, or inside `KairoTooltipView` (`.compact`).
public struct KairoShortcutView: View {
    /// The shortcut string, for example `"⌘["` or `"Page Up"`.
    public var shortcut: String

    /// The cap size system.
    public var size: KairoShortcutSize

    /// VoiceOver label override. Defaults to a spoken form of `shortcut`.
    public var accessibilityLabel: String?

    public init(
        _ shortcut: String,
        size: KairoShortcutSize = .standard,
        accessibilityLabel: String? = nil
    ) {
        self.shortcut = shortcut
        self.size = size
        self.accessibilityLabel = accessibilityLabel
    }

    /// Creates a shortcut view directly from a `KeyboardShortcuts.Shortcut`.
    @MainActor
    public init(
        _ shortcut: KeyboardShortcuts.Shortcut,
        size: KairoShortcutSize = .standard,
        accessibilityLabel: String? = nil
    ) {
        self.init(
            shortcut.keyTokens.joined(separator: " "),
            size: size,
            accessibilityLabel: accessibilityLabel
        )
    }

    private var keyTokens: [KeyToken] {
        var counts: [String: Int] = [:]
        return KairoShortcutParser.keys(from: shortcut).map { key in
            let nextCount = counts[key, default: 0] + 1
            counts[key] = nextCount
            return KeyToken(id: "\(key)#\(nextCount)", key: key)
        }
    }

    public var body: some View {
        HStack(spacing: size.spacing) {
            ForEach(keyTokens) { token in
                KairoShortcutKeycap(key: token.key, size: size)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            accessibilityLabel ?? KairoShortcutParser.spokenLabel(for: shortcut)
        )
    }
}

private struct KeyToken: Identifiable {
    let id: String
    let key: String
}
