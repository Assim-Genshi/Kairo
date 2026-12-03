# `KairoInspectorSection`

Continuous-corner hairline card container for grouping related inspector settings in the Editor sidebar and Export sheet.

## Location

`swift/KairoApp/Sources/KairoDesignSystem/Components/Section/KairoInspectorSection.swift`

## How it works

- Displays an external header row above the card using `TypographyTokens.inspectorSectionTitle`, an optional leading `KairoIcon`, and an optional trailing `accessory` view.
- Wraps the vertical `SpacingTokens.sm` control stack inside a `ColorTokens.primary` card with `RadiusTokens.md` (`style: .continuous`) and `.kairoReflectionBorder(cornerRadius: RadiusTokens.md)`.

## Usage

```swift
KairoInspectorSection("Drop Shadow", icon: .sparkles) {
    KairoSlider("Intensity", value: $intensity, in: 0...1, format: { "\(Int($0 * 100))%" })
}
```
