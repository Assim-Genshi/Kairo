# `KairoChip` Family (`KairoChoiceChip` & Visual Chip Variants)

Modular single-selection chip system built on a shared core (`KairoChipCore`), exported aspect ratios (`KairoChipRatio`), and configurable title placement (`KairoChipTitlePlacement`).

## Location

`swift/KairoApp/Sources/KairoDesignSystem/Components/Chip/`
- `KairoChipCore.swift` — shared tile container, `KairoPressButtonStyle`, reflection hairline when unselected, `BorderTokens.selectedBorder` (`2pt`) `ColorTokens.accentPrimary` border when selected (no accent background fill), and `.noTitle` / `.outside` title rendering.
- `KairoChipRatio.swift` — exported `.square` (1:1), `.fourByThree` (4:3), `.sixteenByNine` (16:9), and `.custom(CGFloat)` ratios.
- `KairoChipTitlePlacement.swift` — `.noTitle` or `.outside` (below the tile).
- `KairoMediaChip.swift` — edge-to-edge image/gradient/color fill (defaults `.fourByThree`, `.noTitle`) for wallpapers and gradients.
- `KairoVisualChip.swift` — custom-drawable 1:1 tile with `.outside` title (e.g. aspect-ratio preview boxes with `kairoDepthShade` + `kairoReflectionBorder`).
- `KairoIconChip.swift` — icon-only 1:1 tile with `.outside` title (e.g. device frames).
- `KairoImageChip.swift` — bundled asset image 1:1 tile with `.outside` title and Kubai icon fallback (e.g. cursor skins and click effects).
- `KairoCurveChip.swift` — spring/motion step-response curve drawn in `ColorTokens.accentPrimary` inside a 1:1 tile with `.outside` title.
- `KairoChoiceChip.swift` — compact text chip using the same `2pt` accent selection border.

## Asset Folders

Place custom PNG/PDF/JPG/WebP assets under `swift/KairoApp/Sources/KairoDesignSystem/Resources/Assets/`:
- `Cursor/`: `cursor-system.png`, `cursor-vector.png`, `cursor-touch.png`
- `Clicks/`: `click-none.png`, `click-circle.png`, `click-ripple.png`

## Usage

```swift
// 4:3 edge-to-edge media chip without title
KairoMediaChip("Sunset", ratio: .fourByThree, titlePlacement: .noTitle, isSelected: isSelected) {
    selectPreset()
} media: {
    LinearGradient(colors: [.orange, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
}

// 1:1 icon chip with title outside
KairoIconChip("Laptop", icon: .laptop, ratio: .square, titlePlacement: .outside, isSelected: isSelected) {
    selectDevice(.laptop)
}

// 1:1 curve chip with title outside
KairoCurveChip("Smooth", samples: samples, ratio: .square, titlePlacement: .outside, isSelected: isSelected) {
    selectSpring(.cursorSmooth)
}
```
