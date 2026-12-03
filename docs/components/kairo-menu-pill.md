# KairoMenuPill

**Files:**
- `swift/KairoApp/Sources/KairoDesignSystem/Components/MenuPill/KairoMenuPill.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/MenuPill/KairoMenuPillButtonStyle.swift`

## How It Works

`KairoMenuPill` is a standalone floating menu pill matching `KairoHintPill`'s geometry and visibility slot (`LayoutTokens.HintPill.slotHeight`), sized tightly to its content width via `KairoMaxWidthLayout` (capped at `LayoutTokens.HintPill.maxWidth`).

- **Clickable Surface (`KairoMenuPillButtonStyle`):** Reads `@Environment(\.kairoIsTranslucent)` to match Kairo's solid or translucent surface style, adds `kairoDepthShade`, `kairoReflectionBorder` (`BorderTokens.hairlineBorder`), elevated `ShadowTokens.controlBlur`, smooth `ColorTokens.hoverWash` lift on hover, and `kairoPressFeedback` scale spring on press.
- **Native Menu:** Uses SwiftUI `Menu` with `.menuStyle(.button)`, `.buttonStyle(KairoMenuPillButtonStyle(...))`, and `.menuIndicator(.hidden)`, replacing the system arrow with Kairo's bundled Kubai `.chevronDown` icon (`LayoutTokens.HintPill.chevronSize`).
- **Anti-Blink Hover:** Hovering smoothly crossfades surface hover wash, leading icon, placeholder text, and trailing chevron opacity over `AnimationTokens.fastAnimation` (150ms) without animating from `Color.clear`.
- **Visibility & Refresh Hook:** Supports `isVisible` opacity transitions (`AnimationTokens.colorTransition`) and an optional `onHoverChange` closure to trigger lazy menu refresh before click.

## How to Use

```swift
KairoMenuPill(
    "Built-in Retina Display",
    icon: .fullscreen,
    onHoverChange: { hovering in
        if hovering { refreshDisplays() }
    }
) {
    Picker("Display", selection: $selectedDisplayID) {
        ForEach(displays) { display in
            Text(display.menuLabel).tag(display.id)
        }
    }
    .pickerStyle(.inline)
    .labelsHidden()
}
```
