# Design Tokens & Rules

All visual constants live in `swift/KairoApp/Sources/KairoDesignSystem/Tokens/`. Views must reference these tokens instead of hardcoding numbers or colors.

## Token Files

| File | Responsibility | Key Values |
| --- | --- | --- |
| `ColorTokens.swift` | Adaptive light/dark surface, text, accent, border, and shadow roles | `primary`, `secondary`, `contentPrimary`, `contentSecondary`, `contentDimmed`, `accentPrimary` (`#fb530b`), `accentSecondary` (`#fe8547`), `borderPrimary`, `borderAccent`, `hoverWash`, `secondaryHover`, `shadowControl`, `shadowToolbar` |
| `SpacingTokens.swift` | Padding/gap/margin scale (`xxs`…`huge`) + `Screen`, `Control`, `Stack` | `xxs = 2`, `xs = 4`, `sm = 8`, `md = 12`, `lg = 16`, `xl = 24`, `xxl = 34`, `huge = 44` |
| `RadiusTokens.swift` | Continuous corner radii + concentric math helpers | `xs = 5`, `sm = 8`, `md = 10`, `lg = 12`, `control = 12`, `card = 18`, `window = 22`, `pill = 999`, `controlContainer = 12`, `controlContainerItem = 8`, `toolbar = 20` |
| `BorderTokens.swift` | Stroke widths only | `hairlineBorder = 0.5` |
| `ShadowTokens.swift` | Blur radii and offsets only | `controlBlur = 2`, `controlOffsetY = 1`, `toolbarBlur = 22`, `toolbarOffsetY = 10` |
| `OpacityTokens.swift` | Whole-view state opacity | `disabled = 0.45`, `hibernated = 0.60`, `placeholder = 0.50`, `pressedReducedMotion = 0.82` |
| `TypographyTokens.swift` | Font sizes and weights | `controlLabel` (`14pt` medium), `controlLabelCompact` (`12.5pt` medium), `segmentLabel` (`14pt` medium), `caption` (`11.5pt` regular) |
| `AnimationTokens.swift` | Durations, springs, press scale | `fast = 0.15`, `defaultColorTransitionDuration = 0.30`, `tabSelectionDuration = 0.30`, `pressScale = 0.97` |
| `LayoutTokens.swift` | Shared control, tab, handle, tooltip, and shortcut geometry | `Controls.regularHeight = 40`, `Controls.compactHeight = 34`, `Controls.regularIconSize = 18`, `Controls.compactIconSize = 16`, `Controls.embeddedItemHeight(for:)` |
| `SolidStyleTokens.swift` | Flat-3D top highlight & bottom shade gradients | `accentTopHighlight`, `accentBottomShade`, `surfaceTopHighlight`, `surfaceBottomShade` |

## Concentric Radius & Height Rules

- **Continuous corners:** Every `RoundedRectangle` and `.clipShape(.rect(...))` passes `style: .continuous`.
- **Uniform control height:** Standalone buttons and padded containers (`KairoSegmentedTabs`, switch groups) all share `LayoutTokens.Controls.regularHeight` (`40pt`) or `compactHeight` (`34pt`).
- **Inner item sizing:** Items inside a container adapt to `LayoutTokens.Controls.embeddedItemHeight(for:)` (`outerHeight - containerInset * 2`, so `40 - 8 = 32pt`).
- **Concentric math:**
  - `RadiusTokens.concentricInner(outer:padding:)` computes `outer - padding` (`12 - 4 = 8pt`).
  - `RadiusTokens.concentricOuter(inner:padding:)` computes `inner + padding` (`12 + 8 = 20pt` for the floating toolbar).

## Color & Transparency Animations

- Never animate between `Color.clear` and a solid color.
- Stack solid views or shapes and animate `.opacity(isActive ? 1.0 : 0.0)` on the target color itself (`0.30s` for selection/state transitions, `0.15s` for hover tints).
- Hover on transparent controls (off-state `KairoSwitch`, unselected `KairoSegmentButton`) only tints foreground text/icons—never adds a hover background fill.
