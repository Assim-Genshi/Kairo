# Kairo Design System Docs

Documentation for `KairoDesignSystem` (`swift/KairoApp/Sources/KairoDesignSystem`). Every UI component uses centralized tokens, `style: .continuous` corners, `BorderTokens.hairlineBorder` (`0.5`), and Kubai Icons (`KairoIconView`).

## Reference

- [Tokens & Geometry](tokens.md) — color roles, spacing scale, concentric radius math, hairline borders, shadows, typography, and color-opacity animations.
- [Capture Targets](capture-targets.md) — Full Screen, Window Picker, and Area Picker architecture.
- [Editor Architecture](editor.md) — `.kairo` packages, 3-row Studio layout, 60fps Metal preview, timeline tracks, and cursor-only cut transitions.
- [Permissions & Signing](permissions.md) — stable code signing in `build.sh` so macOS TCC grants persist across rebuilds.

## Components

| Component | Purpose | Doc |
| --- | --- | --- |
| `KairoIconView` | Renders locally pre-baked Kubai Line template icons across all 4 variants | [kairo-icon.md](components/kairo-icon.md) |
| `KairoButton` | Primary and secondary action buttons (labeled or 1:1 icon-only) | [kairo-button.md](components/kairo-button.md) |
| `KairoSegmentedTabs` | Multi-option segmented tab switcher (labeled or icon-only, optional `onReselect`) | [kairo-segmented-tabs.md](components/kairo-segmented-tabs.md) |
| `KairoSwitch` | Button-styled on/off toggle (standalone or embedded 1:1) | [kairo-switch.md](components/kairo-switch.md) |
| `KairoHintPill` | Standalone floating pill for inline hints, instructions, and permission actions | [kairo-hint-pill.md](components/kairo-hint-pill.md) |
| `KairoMenuPill` | Standalone floating menu pill for selecting displays, windows, or options | [kairo-menu-pill.md](components/kairo-menu-pill.md) |
| `KairoRecordingTimer` | Recessed recording timer pill with start-gated blinking accent dot and monospaced clock | [kairo-recording-timer.md](components/kairo-recording-timer.md) |
| `KairoSlider` | Tokenized inspector slider with readout, double-click reset, and drag callbacks | [kairo-slider.md](components/kairo-slider.md) |
| `KairoInspectorSection` | Continuous-corner hairline card grouping inspector settings | [kairo-inspector-section.md](components/kairo-inspector-section.md) |
| `KairoChoiceChip` | Compact selectable chip for inspector option grids | [kairo-choice-chip.md](components/kairo-choice-chip.md) |
| `KairoColorSwatchButton` | Labeled inspector color picker swatch with optional hex readout | [kairo-color-swatch-button.md](components/kairo-color-swatch-button.md) |
| `KairoToggleRow` | Labeled inspector row with compact capsule toggle switch | [kairo-toggle-row.md](components/kairo-toggle-row.md) |
| `KairoDragHandle` | 2×3 six-dot grip handle for movable floating panels | [kairo-drag-handle.md](components/kairo-drag-handle.md) |
| `KairoToolbarDivider` | Hairline vertical divider for toolbar groups | [kairo-toolbar-divider.md](components/kairo-toolbar-divider.md) |
| `KairoShortcutView` | Tactile keyboard shortcut key caps (`standard` and `compact`) with spoken accessibility labels | [kairo-shortcut.md](components/kairo-shortcut.md) |
| `KairoTooltipView` | Floating capsule tooltip pairing label text and compact `KairoShortcutView` key caps via `KairoTooltipHostView` | [kairo-tooltip.md](components/kairo-tooltip.md) |
