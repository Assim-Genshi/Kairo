import AppKit
import Carbon.HIToolbox
@_exported import KeyboardShortcuts
import SwiftUI

extension KeyboardShortcuts.Shortcut {
    /// Converts this `KeyboardShortcuts.Shortcut` into a SwiftUI `KeyEquivalent`
    /// suitable for `.keyboardShortcut(_:modifiers:)`.
    @MainActor
    public var swiftUIKeyEquivalent: KeyEquivalent? {
        if let key, let special = key.swiftUISpecialKeyEquivalent {
            return special
        }
        if let menuChar = KairoShortcutRenderCache.entry(for: self).menuKeyEquivalent?.first {
            return KeyEquivalent(menuChar)
        }
        return nil
    }

    /// Converts Carbon/AppKit modifier flags into SwiftUI `EventModifiers`.
    public var swiftUIModifiers: SwiftUI.EventModifiers {
        var result: SwiftUI.EventModifiers = []
        let flags = modifiers
        if flags.contains(.command) { result.insert(.command) }
        if flags.contains(.shift) { result.insert(.shift) }
        if flags.contains(.option) { result.insert(.option) }
        if flags.contains(.control) { result.insert(.control) }
        return result
    }

    /// Full SwiftUI `KeyboardShortcut` value for `.keyboardShortcut(_:)`.
    @MainActor
    public var swiftUIKeyboardShortcut: KeyboardShortcut? {
        guard let keyEquivalent = swiftUIKeyEquivalent else { return nil }
        return KeyboardShortcut(keyEquivalent, modifiers: swiftUIModifiers)
    }

    /// Human-readable macOS shortcut label (for example `"⌘Z"`, `"⇧⌘Z"`, `"Space"`, `"←"`).
    @MainActor
    public var displayString: String {
        KairoShortcutRenderCache.entry(for: self).description
    }

    /// Individual modifier and keycap tokens (for example `["⇧", "⌘", "Z"]`).
    @MainActor
    public var keyTokens: [String] {
        var tokens: [String] = []
        let flags = modifiers
        if flags.contains(.control) { tokens.append("⌃") }
        if flags.contains(.option) { tokens.append("⌥") }
        if flags.contains(.shift) { tokens.append("⇧") }
        if flags.contains(.command) { tokens.append("⌘") }

        if let key, let specialLabel = key.specialKeyToken {
            tokens.append(specialLabel)
        } else if let char = KairoShortcutRenderCache.entry(for: self).menuKeyEquivalent {
            tokens.append(char.uppercased())
        }
        return tokens
    }

    /// Resolves a `KeyboardShortcuts.Shortcut` whose key produces `character` on the
    /// user's active ASCII-capable keyboard layout (for example `","` -> keyCode 46 on AZERTY,
    /// 43 on QWERTY; `"z"` -> keyCode 13 on AZERTY, 6 on QWERTY).
    @MainActor
    public static func forCharacter(
        _ character: Character,
        modifiers: NSEvent.ModifierFlags = []
    ) -> KeyboardShortcuts.Shortcut? {
        guard
            let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
            let layoutDataPointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
        else {
            return nil
        }

        let layoutData = unsafeBitCast(layoutDataPointer, to: CFData.self)
        let keyLayout = unsafeBitCast(
            CFDataGetBytePtr(layoutData),
            to: UnsafePointer<CoreServices.UCKeyboardLayout>.self
        )
        let target = String(character).lowercased()

        for keyCode in 0..<128 {
            var deadKeyState: UInt32 = 0
            let maxLength = 4
            var length = 0
            var characters = [UniChar](repeating: 0, count: maxLength)

            let error = CoreServices.UCKeyTranslate(
                keyLayout,
                UInt16(keyCode),
                UInt16(CoreServices.kUCKeyActionDisplay),
                0,
                UInt32(LMGetKbdType()),
                OptionBits(CoreServices.kUCKeyTranslateNoDeadKeysBit),
                &deadKeyState,
                maxLength,
                &length,
                &characters
            )

            guard error == noErr, length > 0 else { continue }
            let rendered = String(utf16CodeUnits: characters, count: length).lowercased()
            if rendered == target {
                return KeyboardShortcuts.Shortcut(
                    KeyboardShortcuts.Key(rawValue: keyCode),
                    modifiers: modifiers
                )
            }
        }

        return nil
    }
}

extension KeyboardShortcuts.Key {
    fileprivate var swiftUISpecialKeyEquivalent: KeyEquivalent? {
        switch self {
        case .return: .return
        case .delete: .delete
        case .deleteForward: .deleteForward
        case .end: .end
        case .escape: .escape
        case .home: .home
        case .space: .space
        case .tab: .tab
        case .pageUp: .pageUp
        case .pageDown: .pageDown
        case .upArrow: .upArrow
        case .rightArrow: .rightArrow
        case .downArrow: .downArrow
        case .leftArrow: .leftArrow
        case .f1: KeyEquivalent(unicodeScalarValue: NSF1FunctionKey)
        case .f2: KeyEquivalent(unicodeScalarValue: NSF2FunctionKey)
        case .f3: KeyEquivalent(unicodeScalarValue: NSF3FunctionKey)
        case .f4: KeyEquivalent(unicodeScalarValue: NSF4FunctionKey)
        case .f5: KeyEquivalent(unicodeScalarValue: NSF5FunctionKey)
        case .f6: KeyEquivalent(unicodeScalarValue: NSF6FunctionKey)
        case .f7: KeyEquivalent(unicodeScalarValue: NSF7FunctionKey)
        case .f8: KeyEquivalent(unicodeScalarValue: NSF8FunctionKey)
        case .f9: KeyEquivalent(unicodeScalarValue: NSF9FunctionKey)
        case .f10: KeyEquivalent(unicodeScalarValue: NSF10FunctionKey)
        case .f11: KeyEquivalent(unicodeScalarValue: NSF11FunctionKey)
        case .f12: KeyEquivalent(unicodeScalarValue: NSF12FunctionKey)
        case .f13: KeyEquivalent(unicodeScalarValue: NSF13FunctionKey)
        case .f14: KeyEquivalent(unicodeScalarValue: NSF14FunctionKey)
        case .f15: KeyEquivalent(unicodeScalarValue: NSF15FunctionKey)
        case .f16: KeyEquivalent(unicodeScalarValue: NSF16FunctionKey)
        case .f17: KeyEquivalent(unicodeScalarValue: NSF17FunctionKey)
        case .f18: KeyEquivalent(unicodeScalarValue: NSF18FunctionKey)
        case .f19: KeyEquivalent(unicodeScalarValue: NSF19FunctionKey)
        case .f20: KeyEquivalent(unicodeScalarValue: NSF20FunctionKey)
        default: nil
        }
    }

    fileprivate var specialKeyToken: String? {
        switch self {
        case .return: "↩"
        case .delete: "⌫"
        case .deleteForward: "⌦"
        case .end: "↘"
        case .escape: "Esc"
        case .home: "↖"
        case .space: "Space"
        case .tab: "⇥"
        case .pageUp: "⇞"
        case .pageDown: "⇟"
        case .upArrow: "↑"
        case .rightArrow: "→"
        case .downArrow: "↓"
        case .leftArrow: "←"
        case .f1: "F1"
        case .f2: "F2"
        case .f3: "F3"
        case .f4: "F4"
        case .f5: "F5"
        case .f6: "F6"
        case .f7: "F7"
        case .f8: "F8"
        case .f9: "F9"
        case .f10: "F10"
        case .f11: "F11"
        case .f12: "F12"
        case .f13: "F13"
        case .f14: "F14"
        case .f15: "F15"
        case .f16: "F16"
        case .f17: "F17"
        case .f18: "F18"
        case .f19: "F19"
        case .f20: "F20"
        default: nil
        }
    }
}

private extension KeyEquivalent {
    init(unicodeScalarValue: Int) {
        guard let scalar = UnicodeScalar(unicodeScalarValue) else {
            self.init("\0")
            return
        }
        self.init(Character(scalar))
    }
}
