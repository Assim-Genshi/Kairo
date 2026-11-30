# KairoMenuPill

**Files:**
- `swift/KairoApp/Sources/KairoDesignSystem/Components/MenuPill/KairoMenuPill.swift`

## How It Works

`KairoMenuPill` is a standalone floating menu pill matching `KairoHintPill`'s geometry, surface, and transition tokens so both pills can share the same reserved toolbar slot (`LayoutTokens.HintPill.slotHeight`) without layout jumps.

- **Surface & Theme Alignment:** Reads `@Environment(\.kairoIsTranslucent)` to match Kairo's solid or translucent surface style (`VisualEffectBackground` + `TranslucentStyleTokens.tintValue`), clips to `LayoutTokens.HintPill.cornerRadius` (`style: .continuous`), and applies `kairoReflectionBorder` with `BorderTokens.hairlineBorder` (`0.5pt`).
- **Native Menu:** Uses SwiftUI `Menu` with `.menuStyle(.button)`, `.buttonStyle(.plain)`, and `.menuIndicator(.hidden)`, replacing the system arrow with Kairo's bundled Kubai `.chevronDown` icon (`LayoutTokens.HintPill.chevronSize`).
- **Anti-Blink Hover:** Hovering smoothly crossfades leading icon, placeholder text, and trailing chevron opacity over `AnimationTokens.fastAnimation` (150ms) without animating from `Color.clear`.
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
