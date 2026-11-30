# KairoDragHandle

**File:** `swift/KairoApp/Sources/KairoDesignSystem/Components/Handle/KairoDragHandle.swift`

## How It Works

`KairoDragHandle` renders a 2-column × 3-row (`6`-dot) grip indicator driven by `LayoutTokens.Handle`:
- `columns = 2`, `rows = 3`, `dotSize = 3`, `dotSpacing = 3`, `horizontalPadding = SpacingTokens.xs` (`4pt`).
- Spans `LayoutTokens.Controls.regularHeight` (`40pt`) vertically to align with sibling toolbar controls.
- Crossfades dot opacity (`150ms`) between `ColorTokens.contentDimmed` at rest and `ColorTokens.contentSecondary` on pointer hover.
- Marked `.accessibilityHidden(true)` since it is a purely visual drag affordance inside a background-draggable `NSPanel`.
- Overlays `KairoWindowDragHandleArea` (`Cursor/KairoWindowDragHandleArea.swift`): an AppKit hit area that shows the open-hand cursor on hover, the closed-hand cursor while the window is being dragged (`performDrag`), and reports hover back to SwiftUI.

## How to Use

Place `KairoDragHandle()` as the leading item inside a floating panel toolbar:

```swift
HStack(spacing: SpacingTokens.Stack.regular) {
    KairoDragHandle()
    KairoSegmentedTabs(selection: $mode, options: options)
}
```
