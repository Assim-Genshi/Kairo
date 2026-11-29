# KairoIcon & KairoIconView

**Files:**
- `swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIcon.swift` (auto-generated)
- `swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIconCache.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIconView.swift`
- `tools/icons/icons.manifest.json` & `tools/icons/export-icons.mjs`

## How It Works

Kairo uses **Kubai Icons** (`kubai-icons`) instead of SF Symbols.
1. `tools/icons/export-icons.mjs` reads `tools/icons/icons.manifest.json`, extracts standalone `line` SVGs from `kubai-icons` into `Resources/Icons/`, and regenerates the `KairoIcon` enum.
2. `KairoIconCache` loads each SVG from `Bundle.module` once, marks `image.isTemplate = true`, and caches the `NSImage` thread-safely.
3. `KairoIconView` wraps the cached image with `.renderingMode(.template)`, `.aspectRatio(contentMode: .fit)`, and `.accessibilityHidden(true)` so it automatically inherits whatever `.foregroundStyle(...)` the parent control applies.

## How to Use

```swift
KairoIconView(.record)
KairoIconView(.settings, size: LayoutTokens.Controls.compactIconSize)
    .foregroundStyle(ColorTokens.contentSecondary)
```

### Adding New Icons

1. Add the kebab-case Kubai icon name to `tools/icons/icons.manifest.json`.
2. Run the export script from `tools/icons/`:
   ```sh
   npm run export
   ```
3. Use the generated camelCase enum member on `KairoIcon` (for example, `"app-window-mac"` becomes `.appWindowMac`).
