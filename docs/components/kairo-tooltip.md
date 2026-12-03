# KairoTooltipView & KairoTooltipHostView

**Files:**
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Tooltip/KairoTooltipView.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Tooltip/KairoTooltipInfoView.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Tooltip/KairoTooltipEdge.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Tooltip/KairoTooltipHostView.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Tooltip/KairoTooltipModifier.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Tooltip/KairoTooltipPlacementLayout.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Tooltip/KairoTooltipPresenter.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Tooltip/KairoHoverTracking.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Tooltip/KairoTooltipWindowProbe.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Tooltip/View+KairoTooltip.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/Tooltip/KairoTooltip+Preview.swift`

## How It Works

`KairoTooltipView` is a floating capsule bubble combining an optional informational label (`KairoTooltipInfoView`) on the leading side and/or compact `KairoShortcutView` (`.compact`) key caps on the trailing side.

- **Bubble Surface & Typography:** Uses `ColorTokens.primary` fill, `ColorTokens.contentSecondary` text (`TypographyTokens.tooltipLabel`), continuous pill corners derived from the resolved height (`LayoutTokens.Tooltip.cornerRadius(forHeight:)`), `kairoReflectionBorder` (`BorderTokens.hairlineBorder`), and tight elevation (`ShadowTokens.tooltipBlur = 4`, `ShadowTokens.tooltipOffsetY = 2`, `ColorTokens.shadowToolbar`).
- **Window-Level Hosting (`KairoTooltipHostView`):** Renders the single active bubble managed by `KairoTooltipPresenter.shared` in an overlay layer at the window root so bubbles are never clipped by sidebars, toolbars, or scroll containers. `KairoTooltipWindowProbe` and `KairoHoverTracking` report frames in AppKit window coordinates so multi-window setups render only in the matching `windowNumber`. The host is click-through (`allowsHitTesting(false)`) and accessibility-hidden.
- **Reliable Hover & Dwell Timing (`KairoTooltipModifier` / `KairoHoverTracking`):** Overlays a click-through AppKit `NSTrackingArea` paired with an `80ms` visible-bounds pointer check so hover exits are never missed and views appearing under a stationary cursor still trigger. After dwelling for `AnimationTokens.tooltipDelay` (`0.45s`), the bubble animates in with an edge-anchored scale/opacity spring (`AnimationTokens.tooltipPresentationScale`, `AnimationTokens.tooltipPresentationBounce`, `AnimationTokens.tooltipFadeDuration`), or `.opacity` alone when Reduce Motion is enabled.
- **Adaptive Placement (`KairoTooltipPlacementLayout` & `KairoTooltipEdge`):** Supports `.top`, `.bottom` (default), `.leading`, and `.trailing` edges spaced by `LayoutTokens.Tooltip.offset` (`SpacingTokens.xs`), automatically flips to the opposite edge when overflowing the window, and clamps within `LayoutTokens.Tooltip.windowMargin` (`SpacingTokens.sm`).

*(Note: [KairoCommandHelpModifier.swift](../../swift/KairoApp/Sources/KairoDesignSystem/Commands/KairoCommandHelpModifier.swift) wraps `.kairoTooltip(_:shortcut:edge:offset:)` via `.kairoTooltip(for:isActive:edge:)` so `KairoCommandDescriptor` controls automatically render `KairoTooltipView` with live `KairoShortcutView` key caps.)*

## How to Use

### 1. Install `KairoTooltipHostView` once at the window root
```swift
ZStack {
    WorkspaceContent()
    KairoTooltipHostView()
}
```

### 2. Attach `.kairoTooltip(...)` to any view
```swift
KairoButton("Split", variant: .secondary, size: .compact) {}
    .kairoTooltip("Split clip at playhead", shortcut: "⌘B", edge: .top)

KairoButton(icon: .settings, accessibilityLabel: "Settings") {}
    .kairoTooltip("Settings")

KairoButton(icon: .keyboard, accessibilityLabel: "Shortcuts") {}
    .kairoTooltip(shortcut: "⌘/")
```

### 3. Render `KairoTooltipView` directly
```swift
KairoTooltipView("Export", shortcut: "⌘E")
KairoTooltipView(shortcut: "⌘⇧Z")
```
