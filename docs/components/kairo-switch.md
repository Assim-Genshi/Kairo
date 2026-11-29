# KairoSwitch

**Files:**
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Switch/KairoSwitch.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Switch/KairoSwitchStyle.swift`

## How It Works

`KairoSwitch` is a custom button-styled on/off toggle (replacing macOS default toggle switches) that supports both standalone and container-embedded placement:

- **Visual States:**
  - **On:** `ColorTokens.primary` background, `0.5pt` hairline bevel border, `ShadowTokens.controlBlur`, and `ColorTokens.accentPrimary` text/icon (`ColorTokens.accentSecondary` on hover).
  - **Off:** No background (`ColorTokens.primary.opacity(0.0)`), no border, and `ColorTokens.contentSecondary` text/icon (`ColorTokens.contentPrimary` on hover—no hover background fill).
  - **Optional `offIcon`:** Smoothly crossfades opacity (`300ms`) between `icon` (on) and `offIcon` (off).
- **Standalone vs. Embedded (`isEmbedded`):**
  - `isEmbedded: false` (default): outer height is `size.height` (`40pt`), corner radius is `RadiusTokens.control` (`12pt`), and icon-only mode is `40×40pt`.
  - `isEmbedded: true`: adapts inside a `40pt` container padded by `SpacingTokens.Control.containerInset` (`4pt`), filling `maxHeight: .infinity` with concentric inner radius `RadiusTokens.controlContainerItem` (`8pt`). Icon-only switches use `LayoutTokens.Controls.embeddedItemHeight(for: size.height)` (`32×32pt`), keeping the **switch** 1:1 while the outer group container wraps multiple switches cleanly.
- **Anti-Blink Color Transitions:** Foreground states are stacked in a `ZStack` and background/border/shadow animate `.opacity(isOn ? 1.0 : 0.0)` over `AnimationTokens.colorTransition` (`300ms`)—never interpolating from `Color.clear`.

## How to Use

### Standalone switch
```swift
@State private var isMicOn = false

KairoSwitch(
    "Mic",
    icon: .mic,
    offIcon: .micOff,
    isOn: $isMicOn
)
```

### Embedded 1:1 icon-only switches inside a shared container
```swift
HStack(spacing: SpacingTokens.Control.containerItemGap) {
    KairoSwitch(
        icon: .mic,
        offIcon: .micOff,
        accessibilityLabel: "Microphone",
        isOn: $isMicEnabled,
        isEmbedded: true
    )
    KairoSwitch(
        icon: .volume2,
        offIcon: .volumeX,
        accessibilityLabel: "System Audio",
        isOn: $isSystemAudioEnabled,
        isEmbedded: true
    )
}
.padding(SpacingTokens.Control.containerInset)
.frame(height: LayoutTokens.Controls.regularHeight)
.background(ColorTokens.secondary)
.clipShape(.rect(cornerRadius: RadiusTokens.controlContainer, style: .continuous))
.overlay {
    RoundedRectangle(cornerRadius: RadiusTokens.controlContainer, style: .continuous)
        .strokeBorder(ColorTokens.borderPrimary, lineWidth: BorderTokens.hairlineBorder)
}
```
