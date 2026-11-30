# KairoHintPill

**Files:**
- `swift/KairoApp/Sources/KairoDesignSystem/Components/HintPill/KairoHintPill.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/HintPill/KairoHintPillTone.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/HintPill/KairoHintPillAction.swift`

## How It Works

`KairoHintPill` is a standalone floating pill for non-blocking status hints, picker instructions, and permission notices.

- **Surface & Theme Alignment:** Automatically reads `@Environment(\.kairoIsTranslucent)` to match Kairo's solid or translucent surface style (`VisualEffectBackground` + `TranslucentStyleTokens.tintValue`), clips to `LayoutTokens.HintPill.cornerRadius` (`style: .continuous`), and applies `kairoReflectionBorder` with `BorderTokens.hairlineBorder` (`0.5pt`).
- **Tones (`KairoHintPillTone`):**
  - `.neutral`: `ColorTokens.contentSecondary` icon and `ColorTokens.borderPrimary` reflection edge.
  - `.accent`: `ColorTokens.accentPrimary` icon and `ColorTokens.borderAccent` reflection edge.
- **Optional Action & Dismiss:** Accepts an optional `KairoHintPillAction` (rendered as a compact `KairoButton`) and an optional `onDismiss` closure (rendered as a compact 1:1 `.x` `KairoButton`).

## How to Use

### Simple instruction pill
```swift
KairoHintPill("Click a window to select it · Esc to cancel", icon: .appWindowMac)
```

### Actionable permission / status pill
```swift
KairoHintPill(
    "Screen Recording permission is required to capture.",
    icon: .fullscreen,
    tone: .accent,
    action: KairoHintPillAction(title: "Open Settings") {
        openSettings()
    },
    onDismiss: {
        banner = nil
    }
)
```
