import Foundation

/// Splits a shortcut string into the keys rendered by `KairoShortcutView`.
///
/// Modifier symbols and single characters each become their own key, while named
/// keys such as `Esc`, `Tab`, or `Page Up` stay together as one cap.
public enum KairoShortcutParser {
    /// Named keys that represent a single physical key even though they contain
    /// more than one character. Longest names are matched first, so `Page Down`
    /// is never split into `Page` and `Down`, and `F12` is never split into `F1` and `2`.
    public static let namedKeys: [String] = [
        "Escape", "Backspace", "Page Down", "Page Up", "Return", "Delete",
        "Enter", "Space", "Home", "End", "Help", "Tab", "Esc",
    ] + (1...20).map { "F\($0)" }

    /// Named keys ordered longest-first, prepared once instead of per parse.
    private static let orderedNamedKeys: [String] = namedKeys.sorted { $0.count > $1.count }

    /// Symbol modifiers and special keys mapped to the words VoiceOver reads.
    private static let spokenModifiers: [Character: String] = [
        "⌘": "Command",
        "⇧": "Shift",
        "⌥": "Option",
        "⌃": "Control",
        "⌫": "Delete",
        "⌦": "Forward Delete",
        "⏎": "Return",
        "↩": "Return",
        "⎋": "Escape",
        "⇥": "Tab",
        "␣": "Space",
        "⇞": "Page Up",
        "⇟": "Page Down",
        "↖": "Home",
        "↘": "End",
        "↑": "Up Arrow",
        "↓": "Down Arrow",
        "←": "Left Arrow",
        "→": "Right Arrow",
    ]

    /// Splits a shortcut into its individual keys, preserving order.
    ///
    /// Whitespace between keys is ignored. An empty or whitespace-only string
    /// yields no keys.
    public static func keys(from shortcut: String) -> [String] {
        let trimmed = shortcut.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let characters = Array(trimmed)
        var keys: [String] = []
        var index = 0

        while index < characters.count {
            if characters[index].isWhitespace {
                index += 1
                continue
            }

            if let name = orderedNamedKeys.first(where: { candidate in
                let end = index + candidate.count
                guard end <= characters.count else { return false }
                let slice = String(characters[index..<end])
                return slice.caseInsensitiveCompare(candidate) == .orderedSame
            }) {
                keys.append(String(characters[index..<(index + name.count)]))
                index += name.count
            } else {
                keys.append(String(characters[index]))
                index += 1
            }
        }

        return keys
    }

    /// The shortcut as a spoken phrase for accessibility labels.
    ///
    /// `⌘⇧P` becomes `Command Shift P`; keys without a spoken name are read as
    /// written.
    public static func spokenLabel(for shortcut: String) -> String {
        keys(from: shortcut)
            .map { key in
                let characters = Array(key)
                guard characters.count == 1, let spoken = spokenModifiers[characters[0]] else {
                    return key
                }
                return spoken
            }
            .joined(separator: " ")
    }
}
