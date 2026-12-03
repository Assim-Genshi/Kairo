# KairoRecordingTimer

**Files:**
- `swift/KairoApp/Sources/KairoDesignSystem/Components/RecordingTimer/KairoRecordingTimer.swift`

## How It Works

`KairoRecordingTimer` is a recessed timer container matching `KairoSegmentedTabs`'s outer height (`LayoutTokens.Controls.regularHeight`), background surface (`ColorTokens.secondary`), and continuous corner radius (`LayoutTokens.RecordingTimer.containerRadius`).

- **Accent Styling:** Renders a circular indicator dot (`LayoutTokens.RecordingTimer.dotSize`) and monospaced semibold digits (`TypographyTokens.timer`) in `ColorTokens.accentPrimary`.
- **Start-Gated Blinking:** The dot stays steady at full opacity while `isBlinking` is `false` (for example during countdown or pipeline startup) and smoothly pulses between `1.0` and `OpacityTokens.recordingDotDimmed` over `AnimationTokens.recordingDotBlink` only once `isBlinking` becomes `true` (and Reduce Motion is off).
- **Paused Feedback (`isPaused`):** When paused, pulsing stops immediately, the dot smoothly morphs into compact pause bars (`||`) inside the same `8×8pt` slot, the digits crossfade via solid-color opacity from `ColorTokens.accentPrimary` to `ColorTokens.contentSecondary`, and the capsule performs a brief tactile spring feedback pulse (skipped under Reduce Motion).
- **Zero-Jitter Digits:** Uses `.monospacedDigit()` with `.contentTransition(.numericText())` so ticking seconds never shift the container's width.

## How to Use

```swift
KairoRecordingTimer(
    model.timerText,
    isBlinking: model.phase.isIndicatorBlinking,
    isPaused: model.phase.isPaused
)
```
