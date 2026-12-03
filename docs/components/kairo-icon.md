# KairoIcon & KairoIconView

**Files:**
- `swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIcon.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIconCache.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIconVariantEnvironment.swift`
- `swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIconView.swift`

## How It Works

Kairo uses **Kubai Icons** natively via the [`KubaiIcons`](https://github.com/kubai087/kubai-icons-swift) Swift package instead of SF Symbols.
1. `KairoIcon` is a typealias to `KubaiLineName`, giving compile-time type-safe access to every Kubai Line icon.
2. `KairoIconView` wraps `KubaiLineIcon` (`strokeWidth: 1.75`) using the active `\.kairoIconVariant` environment value (`.outline`, `.lineDuo`, `.fill`, or `.solidTint`, controlled in Settings via `.kairoIconVariant(...)`) and masks `.foreground` so it inherits whatever `.foregroundStyle(...)` the parent control applies (preserving two-tone shading via `.luminanceToAlpha()` for `.lineDuo` and `.solidTint`).
3. `KairoIconCache` renders and caches template `NSImage`s via `ImageRenderer` for AppKit surfaces such as `NSStatusBar`.

## How to Use

```swift
KairoIconView(.record)
KairoIconView(.settings, size: LayoutTokens.Controls.compactIconSize)
    .foregroundStyle(ColorTokens.contentSecondary)
```

### Adding New Icons

All Kubai Line icons are already available directly on `KairoIcon` (`KubaiLineName`)—for example, `"app-window-mac"` is `.appWindowMac`. To pull newer icons from upstream, update the `kubai-icons-swift` package version in `swift/KairoApp/Package.swift`.
