# Kairo Design System Docs

Documentation for `KairoDesignSystem` (`swift/KairoApp/Sources/KairoDesignSystem`). Every UI component uses centralized tokens, `style: .continuous` corners, `BorderTokens.hairlineBorder` (`0.5`), and Kubai Icons (`KairoIconView`).

## Reference

- [Tokens & Geometry](tokens.md) — color roles, spacing scale, concentric radius math, hairline borders, shadows, typography, and color-opacity animations.

## Components

| Component | Purpose | Doc |
| --- | --- | --- |
| `KairoIconView` | Renders bundled Kubai SVG icons as template images | [kairo-icon.md](components/kairo-icon.md) |
| `KairoButton` | Primary and secondary action buttons (labeled or 1:1 icon-only) | [kairo-button.md](components/kairo-button.md) |
| `KairoSegmentedTabs` | Multi-option segmented tab switcher (labeled or icon-only) | [kairo-segmented-tabs.md](components/kairo-segmented-tabs.md) |
| `KairoSwitch` | Button-styled on/off toggle (standalone or embedded 1:1) | [kairo-switch.md](components/kairo-switch.md) |
| `KairoDragHandle` | 2×3 six-dot grip handle for movable floating panels | [kairo-drag-handle.md](components/kairo-drag-handle.md) |
| `KairoToolbarDivider` | Hairline vertical divider for toolbar groups | [kairo-toolbar-divider.md](components/kairo-toolbar-divider.md) |
