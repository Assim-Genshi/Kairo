# Kairo Agent Rules

## Core Rules

1. **Strict Instruction Following**:
   - Do **not** do anything that was not explicitly requested.
   - Do not revert or overwrite changes the user made after you.
   - Do not make assumptions, add extra unrequested features, or modify unrelated code.

2. **Component File Isolation**:
   - Every UI component must live in its own separate Swift file.
   - Do not combine multiple distinct UI components into a single file.
   - Component previews may live in a `<Component>+Preview.swift` file or inside the component's file behind `#if DEBUG`.

3. **Single Source of Truth (Design Tokens)**:
   - Reusable values (paddings, gaps, margins, border widths, corner radii, shadow values, sizing) must not be hardcoded in views.
   - All shared values must be defined in the centralized token files under `swift/KairoApp/Sources/KairoDesignSystem/Tokens/`.
   - Always use `style: .continuous` for corner-radius shapes.
   - Prefer the existing scale. Do not add a component-specific height, radius, or spacing constant when a shared token already exists.

---

## Design System

### 1. Tokens & Geometry

- `SpacingTokens` — the single padding/gap/margin scale (`xxs`…`huge`) plus semantic aliases (`Screen`, `Control`, `Stack`).
- `RadiusTokens` — every corner radius (`xs`, `sm`, `md`, `lg`, `control`, `card`, `window`, `pill`). **Every** corner radius shape must use `style: .continuous`.
- `BorderTokens` — stroke widths only (`hairlineBorder = 0.5` is the main app border used everywhere a border is drawn). Border **colors** are theme roles in `ColorTokens`.
- `ShadowTokens` — blur and offsets only. Shadow **colors** are theme roles in `ColorTokens`.
- `OpacityTokens` — whole-view state opacity (`disabled`, `hibernated`, `placeholder`). Not color alpha.
- `TypographyTokens` — font sizes and weights.
- `AnimationTokens` — durations, springs, press scales, modal/tooltip timing, and color/tab transition durations (`fast`, `defaultColorTransitionDuration`, `tabSelectionDuration`).
- `LayoutTokens` — tooltip, shortcut, and segmented-tab geometry. `LayoutTokens.Controls` is the shared size system for every control (buttons, sliders, tabs, fields).
- `SolidStyleTokens` — the light/dark flat-3D solid-component styles.
- `ColorTokens` — semantic theme color roles (`primary`, `secondary`, `contentPrimary`, `contentSecondary`, `contentDimmed`, `accentPrimary`, `accentSecondary`, plus theme border/shadow/hover roles).

### 2. Container Sizing & Uniform Control Heights

- Any control container that holds inner items (such as segmented tabs or grouped switches) must use the shared outer height from `LayoutTokens.Controls`—the exact same outer height as standalone buttons and inputs.
- Items inside a container must adapt to the container's height and padding (e.g. `.frame(maxHeight: .infinity)` and `.aspectRatio(1, contentMode: .fit)` for 1:1 icon-only items), never pushing the container taller than `LayoutTokens.Controls`.

### 3. Concentric Radius Math & Continuous Corners

- Every rounded rectangle and clip shape must specify `style: .continuous`.
- Always derive nested and outer corner radii mathematically from existing tokens—never hardcode unrelated inner/outer radii:
  - Inner item inside a padded container: `innerRadius = outerRadius - containerPadding` (e.g. `segmentItemRadius = segmentContainerRadius - containerPadding`).
  - Outer shell wrapping controls: `outerRadius = childRadius + shellPadding` (e.g. `toolbarRadius = controlRadius + toolbarPadding`).

### 4. Color & Transparency Animations (Critical)

This section is load-bearing. Hover and selection colors have flashed/blinked before when these rules were violated.

- **Never animate directly between `Color.clear` and a solid color**:
  - `Color.clear` interpolates through undefined/grayish color channels during transitions, causing muddy visual artifacts.
  - **Standard Color Opacity Animation Pattern**: Always animate the opacity on the target solid color itself:
    - `targetColor.opacity(isActive ? 1.0 : 0.0)`
  - Standard duration for theme and selection color transitions is **300ms** (`AnimationTokens.defaultColorTransitionDuration` / `AnimationTokens.tabSelectionDuration`). Hover tint feedback uses `AnimationTokens.fast` (150ms).

### 5. Borders, Hover & Icons

- Use `BorderTokens.hairlineBorder` (`0.5`) everywhere there is a border.
- Hover on tabs or switches that have no background must only change text/icon color—do not add a hover background fill.
- Use Kubai Icons (`KairoIcon` / `KairoIconView`, synced via `tools/icons/`) for all iconography. Do not use SF Symbols.
