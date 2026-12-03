# `KairoToggleRow`

Labeled inspector row pairing a title, optional subtitle, and a compact continuous-capsule toggle switch.

## Location

`swift/KairoApp/Sources/KairoDesignSystem/Components/Toggle/KairoToggleRow.swift`

## How it works

- Uses `LayoutTokens.Controls` sizing (`size.height`, defaulting to `.compact` `34pt`), `ColorTokens.secondary` outer track (`LayoutTokens.Toggle.trackWidth(for: size.height)`), `LayoutTokens.Toggle.containerInset` (`SpacingTokens.Control.containerInset`), and `RadiusTokens.controlContainer` (`style: .continuous`).
- The sliding handle fills `embeddedItemHeight(for: size.height)` with concentric `LayoutTokens.Toggle.handleRadius`, `ColorTokens.primary`, `kairoDepthShade`, `kairoReflectionBorder` (`SolidStyleTokens`), `ShadowTokens.controlBlur`, and `.kairoPressFeedback`.
- Inside the handle sits the shared `KairoHandlePill` component (`KairoHandlePill.swift`), switching smoothly between neutral (`contentDimmed`/`contentSecondary`) when off and accent (`accentPrimary`/`accentSecondary`) when on.
- Respects `@Environment(\.accessibilityReduceMotion)` and exposes standard accessibility labels and `"On"`/`"Off"` values.

## Usage

```swift
KairoToggleRow(
    "Enhance Voice",
    subtitle: "Gentle denoise and leveling for microphone audio",
    isOn: $enhanceMic
)
```
