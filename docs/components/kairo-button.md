# KairoButton

**Files:**
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Button/KairoButton.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Button/KairoButtonStyle.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Button/KairoButtonVariant.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Button/KairoButtonSize.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Button/KairoButtonIconPlacement.swift`

## How It Works

`KairoButton` provides primary and secondary action buttons built on `KairoButtonStyle`:
- **Variants (`KairoButtonVariant`):**
  - `.primary`: `ColorTokens.accentPrimary` (`#fb530b`) fill with `.white` text/icon, top catchlight bevel border (`SolidStyleTokens.accentTopHighlight` → `accentBottomShade`, `0.5pt`), and `ShadowTokens.controlBlur` shadow. Hover crossfades `ColorTokens.accentSecondary` (`#fe8547`) over `baseFill` using `AnimationTokens.fastAnimation` (`150ms`).
  - `.secondary`: `ColorTokens.secondary` fill with `ColorTokens.contentSecondary` text/icon and a subtle bevel hairline border. Hover crossfades `ColorTokens.secondaryHover` (`150ms`).
- **Sizing (`KairoButtonSize`):** `.regular` (`40pt` height, `18pt` icon) or `.compact` (`34pt` height, `16pt` icon) from `LayoutTokens.Controls`.
- **1:1 Icon-Only Mode:** Initializing without a title locks both width and height to `size.height` (`40×40` or `34×34`) with zero horizontal padding, while requiring an `accessibilityLabel` for VoiceOver.
- **Corners & Press:** Continuous `RadiusTokens.control` (`12pt`), `AnimationTokens.pressScale` (`0.97`), and `OpacityTokens.disabled` (`0.45`) when disabled. Respects `accessibilityReduceMotion`.

## How to Use

### Labeled button with optional Kubai icon (`leading` or `trailing`)
```swift
KairoButton("Record", icon: .record, variant: .primary) {
    startRecording()
}

KairoButton("Continue", icon: .chevronRight, iconPlacement: .trailing, variant: .primary) {
    nextStep()
}

KairoButton("Cancel", variant: .secondary, size: .compact) {
    dismiss()
}
```

### 1:1 icon-only button
```swift
KairoButton(
    icon: .x,
    accessibilityLabel: "Close Toolbar",
    variant: .secondary
) {
    close()
}
```
