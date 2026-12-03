# KairoShortcutView

**Files:**
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Shortcut/KairoShortcutView.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Shortcut/KairoShortcutKeycap.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Shortcut/KairoShortcutSize.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Shortcut/KairoShortcutParser.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Shortcut/KairoShortcut+Preview.swift`

## How It Works

`KairoShortcutView` renders a keyboard shortcut string (or `KeyboardShortcuts.Shortcut`) as individual tactile key caps (`KairoShortcutKeycap`), one cap per key. It works both standalone in menus/rows (`.standard`) and embedded on the trailing side of `KairoTooltipView` (`.compact`).

- **Parser (`KairoShortcutParser`):** Splits shortcut strings into ordered keys (`keys(from:)`), stripping whitespace while preserving multi-character named keys (`Esc`, `Tab`, `Return`, `Page Up`, `Page Down`, `F1`–`F20`, etc.) via longest-first matching. Also builds VoiceOver phrases via `spokenLabel(for:)` (for example `"⌘⇧P"` → `"Command Shift P"`).
- **Proportional Sizing (`KairoShortcutSize`):**
  - `.standard`: `LayoutTokens.Shortcut.keyHeight` (`22pt`) for lists, inspector rows, and command rows.
  - `.compact`: `LayoutTokens.Shortcut.compactKeyHeight` (`18pt`, derived as `keyHeight - SpacingTokens.xs`) for `KairoTooltipView`.
  - Outer corner radius (`0.28×`), horizontal padding (`0.32×`), font size (`0.52×` via `TypographyTokens.shortcutKeycap(size:)`), and inter-cap gap (`0.18×`) all derive from `keyHeight`.
- **Key Cap Styling (`KairoShortcutKeycap`):** Renders `ColorTokens.contentPrimary` text inside a `ColorTokens.hoverWash` inner cap (`style: .continuous` concentric corner radius) nested within a `ColorTokens.borderPrimary` outer shell that is `BorderTokens.hairlineBorder` (`0.5pt`) on the top and sides and `2×` (`1.0pt`) along the bottom edge to read as a physical key.
- **Accessibility:** Collapses individual caps with `.accessibilityElement(children: .ignore)` and defaults the label to `KairoShortcutParser.spokenLabel(for:)`.

## How to Use

### String-based shortcuts
```swift
KairoShortcutView("⌘⇧P")
KairoShortcutView("⌘B", size: .compact)
KairoShortcutView("Page Up")
```

### `KeyboardShortcuts.Shortcut` integration
```swift
let shortcut = KeyboardShortcuts.Shortcut(.z, modifiers: .command)
KairoShortcutView(shortcut, size: .standard)
```
