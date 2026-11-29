# KairoToolbarDivider

**File:** `swift/KairoApp/Sources/KairoDesignSystem/Components/Divider/KairoToolbarDivider.swift`

## How It Works

`KairoToolbarDivider` draws a vertical hairline separator between control groups inside toolbars:
- Width: `BorderTokens.hairlineBorder` (`0.5pt`).
- Height: `LayoutTokens.Controls.dividerHeight` (`regularHeight - SpacingTokens.sm * 2 = 24pt`).
- Color: `ColorTokens.borderPrimary`.
- Marked `.accessibilityHidden(true)` as a decorative separator.

## How to Use

```swift
HStack(spacing: SpacingTokens.Stack.regular) {
    KairoSegmentedTabs(selection: $mode, options: options)
    KairoToolbarDivider()
    RecordingActionControlsView(...)
}
```
