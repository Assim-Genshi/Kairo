# KairoIcon & KairoIconView

**Files:**
- `swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIcon.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIconVariant.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIconCache.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIconVariantEnvironment.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIconView.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Resources/Icons/` (baked high-DPI template PNGs)
- `tools/icon-bake/` (standalone dev-only generator using `kubai-icons-swift`)
- `scripts/sync-icons.sh` (1-command icon sync script)

## How It Works

Kairo uses **Kubai Line Icons** instead of SF Symbols, **pre-baked locally** for zero-delay startup:

1. `KairoIcon` is a local type-safe enum listing only the Kubai Line icons Kairo actually uses (e.g. `case wandSparkles = "wand-sparkles"`).
2. `KairoIconVariant` (typealiased as `KubaiLineVariant` for compatibility) defines all 4 Kubai Line variants: `.outline`, `.lineDuo`, `.fill`, and `.solidTint`, controlled globally via `.kairoIconVariant(...)`.
3. Every icon in `KairoIcon` is pre-rendered offline by `tools/icon-bake` into crisp 96×96 px (24 pt @4×) template PNGs under `KairoDesignSystem/Resources/Icons/<variant>/<name>.png`.
4. `KairoIconCache` loads and caches those template PNGs directly from `Bundle.module` in under 1 ms, and `KairoIconView` renders them with `.renderingMode(.template)` so they inherit `.foregroundStyle(...)` cleanly on the very first frame.
5. `KairoApp` has **no runtime dependency** on `kubai-icons-swift` — avoiding the 5 MB JSON catalog decode at launch and keeping the app bundle lean.

## How to Use

```swift
KairoIconView(.record)
KairoIconView(.settings, size: LayoutTokens.Controls.compactIconSize)
    .foregroundStyle(ColorTokens.contentSecondary)
```

## Adding New Icons

1. **Add the icon case** to `swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIcon.swift` using its upstream Kubai Line name as the raw value:

   ```swift
   case wandSparkles = "wand-sparkles"
   ```

2. **Bake the assets** by running:

   ```bash
   ./scripts/sync-icons.sh
   ```

   This runs the standalone `tools/icon-bake` tool (the only target that imports `kubai-icons-swift`), validates every case against `KubaiLineName`, renders crisp 96×96 px template PNGs for all 4 variants into `swift/KairoApp/Sources/KairoDesignSystem/Resources/Icons/`, and cleans up stale PNGs for any removed cases.

3. **Verify** with the design-system test suite:

   ```bash
   swift test --package-path swift/KairoApp -j 2 --filter KairoDesignSystemTests/testAllKairoIconsHaveBakedTemplateAssets
   ```

   `testAllKairoIconsHaveBakedTemplateAssets` checks every `KairoIcon` case across all 4 variants and fails immediately if a newly added case has not been baked yet.

### Updating Upstream Kubai Icons

To pull newer icons from upstream, bump the `kubai-icons-swift` version requirement in `tools/icon-bake/Package.swift` and re-run `./scripts/sync-icons.sh`.
