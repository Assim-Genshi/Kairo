# KairoSegmentedTabs

**Files:**
- `swift/KairoApp/Sources/KairoDesignSystem/Components/SegmentedTabs/KairoSegmentedTabs.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/SegmentedTabs/KairoSegmentButton.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/SegmentedTabs/KairoSegmentOption.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/SegmentedTabs/KairoSegmentedTabsVariant.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Components/SegmentedTabs/KairoSegmentedTabsAxis.swift`

## How It Works

`KairoSegmentedTabs` is a generic single-selection mode switcher (`Value: Hashable & Sendable`) for mutually exclusive choices (such as capture source modes, background modes, and editor sidebar rail tabs).

- **Variants (`KairoSegmentedTabsVariant`):**
  - `.contained` (default): `ColorTokens.secondary` outer container padded by `LayoutTokens.SegmentedTabs.containerInset` with `LayoutTokens.SegmentedTabs.containerRadius` (`style: .continuous`) and concentric inner `itemRadius`.
  - `.bare`: No container background and no outer padding; the active indicator uses `RadiusTokens.control`.
- **Orientations (`KairoSegmentedTabsAxis`):**
  - `.horizontal` (default): `HStack` row matching `size.height` (`LayoutTokens.Controls`), icon beside label.
  - `.vertical`: `VStack` column with larger stacked icon (`LayoutTokens.SegmentedTabs.verticalIconSize`) above label (`TypographyTokens.verticalSegmentLabel`), used by `EditorSidebarRailView`.
- **Inner Tab Geometry (`KairoSegmentButton`):**
  - Fills the available inner height (`maxHeight: .infinity`).
  - Concentric inner corner radius: `LayoutTokens.SegmentedTabs.itemRadius` (`12 - 4 = 8pt`, `.continuous`).
  - Icon-only options get a 1:1 square width equal to `LayoutTokens.Controls.embeddedItemHeight(for: size.height)` (`32×32pt` at regular size).
- **Selection & Hover Animations (No Blinking):**
  - The active pill uses `ColorTokens.primary`, a `0.5pt` bevel border, `ShadowTokens.controlBlur`, and `.matchedGeometryEffect` sliding over `AnimationTokens.tabSelection` (`300ms`). When Reduce Motion is active, it crossfades `ColorTokens.primary.opacity(isSelected ? 1.0 : 0.0)`.
  - Text/icon foreground colors stack `contentSecondary`, hover `contentPrimary`, and selected `contentPrimary` in a `ZStack` animating `.opacity(...)` (`150ms` hover, `300ms` selection). Unselected hover **never** adds a background fill.

## How to Use

### Define options (labeled or icon-only)
```swift
let options: [KairoSegmentOption<CaptureMode>] = [
    KairoSegmentOption(value: .fullScreen, icon: .fullscreen, accessibilityLabel: "Full Screen"),
    KairoSegmentOption(value: .window, icon: .appWindowMac, accessibilityLabel: "Window"),
    KairoSegmentOption(value: .area, icon: .crop, accessibilityLabel: "Selected Area"),
]

// Or labeled:
let labeledOptions = [
    KairoSegmentOption(value: .fullScreen, title: "Full Screen", icon: .fullscreen),
    KairoSegmentOption(value: .window, title: "Window", icon: .appWindowMac),
]
```

### Render the tabs
```swift
@State private var mode: CaptureMode = .fullScreen

KairoSegmentedTabs(selection: $mode, options: options)
```
