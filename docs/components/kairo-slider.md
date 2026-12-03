# `KairoSlider`

Tokenized inspector slider with formatted readout, double-click default reset, and drag lifecycle callbacks for undo coalescing.

## Location

`swift/KairoApp/Sources/KairoDesignSystem/Components/Slider/KairoSlider.swift`

## How it works

- Renders a `ColorTokens.secondary` outer container (`size.height` from `LayoutTokens.Controls`, `RadiusTokens.controlContainer` with `style: .continuous`) padded by `LayoutTokens.Slider.containerInset` (`SpacingTokens.Control.containerInset`), matching `KairoSegmentedTabs`.
- Inside the container sits a `ColorTokens.primary` filled slider bar (`LayoutTokens.Slider.barRadius`, `kairoDepthShade`, `kairoReflectionBorder`, `ShadowTokens.controlBlur`) with a `4pt`-wide `ColorTokens.accentPrimary` pill handle (`LayoutTokens.Slider.handleWidth`) inset at the trailing end of the bar.
- Uses `DragGesture(minimumDistance: 0)` for smooth scrubbing across the full width, plus `.onTapGesture(count: 2)` to reset to `defaultValue` when provided.
- Fires `onEditingChanged(true)` on drag start and `onEditingChanged(false)` on release so editor controls can coalesce rapid slider drags into one undo step and defer audio buffer rebuilds until drag end.

## Usage

```swift
KairoSlider(
    "Padding",
    value: $padding,
    in: 0...30,
    defaultValue: 10,
    format: { String(format: "%.0f%%", $0) },
    onEditingChanged: { editing in
        if !editing { model.flushAudioRebuild() }
    }
)
```
