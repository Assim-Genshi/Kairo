import SwiftUI
import KairoDesignSystem

/// Confirm / Cancel floating action bar anchored beneath the active area selection,
/// moving to the vertical center inside the selection when there is not enough room below.
struct AreaSelectionActionBar: View {
    let selection: CGRect
    let bounds: CGSize
    let confirmTitle: String
    let onCancel: () -> Void
    let onConfirm: () -> Void
    /// Reports the bar's frame in the `AreaPickerOverlayView.coordinateSpaceName` space.
    let onFrameChange: (CGRect) -> Void

    var body: some View {
        HStack(spacing: SpacingTokens.Stack.tight) {
            KairoButton("Cancel", variant: .secondary, size: .compact, action: onCancel)
            KairoButton(confirmTitle, icon: .check, variant: .primary, size: .compact, action: onConfirm)
        }
        .onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .named(AreaPickerOverlayView.coordinateSpaceName))
        } action: { frame in
            onFrameChange(frame)
        }
        .position(Self.position(for: selection, in: bounds))
    }

    static func position(for selection: CGRect, in bounds: CGSize) -> CGPoint {
        let barHeight = LayoutTokens.Controls.compactHeight
        let offset = LayoutTokens.Picker.actionBarOffset
        let fitsBelow = selection.maxY + barHeight + offset * 2 < bounds.height
        let minY = (barHeight / 2) + offset
        let maxY = max(minY, bounds.height - (barHeight / 2) - offset)

        let y = fitsBelow
            ? selection.maxY + offset + (barHeight / 2)
            : min(max(selection.midY, minY), maxY)

        let horizontalMargin = LayoutTokens.Picker.actionBarHorizontalMargin
        let x = min(
            max(selection.midX, horizontalMargin),
            max(horizontalMargin, bounds.width - horizontalMargin)
        )
        return CGPoint(x: x, y: y)
    }
}
