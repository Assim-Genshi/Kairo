import SwiftUI
import KairoDesignSystem

/// Live "W × H" pixel-point dimension pill positioned near the top edge of an area selection.
struct AreaSelectionDimensionsBadge: View {
    let selection: CGRect
    let bounds: CGSize

    var body: some View {
        let widthText = Int(selection.width.rounded())
        let heightText = Int(selection.height.rounded())
        let badgeY = selection.minY > LayoutTokens.Controls.compactHeight + LayoutTokens.Picker.labelBadgeOffset * 2
            ? selection.minY - (LayoutTokens.Controls.compactHeight / 2) - LayoutTokens.Picker.labelBadgeOffset
            : selection.minY + (LayoutTokens.Controls.compactHeight / 2) + LayoutTokens.Picker.labelBadgeOffset

        KairoHintPill("\(widthText) × \(heightText)")
            .position(
                x: min(
                    max(selection.midX, LayoutTokens.Picker.badgeHorizontalMargin),
                    max(LayoutTokens.Picker.badgeHorizontalMargin, bounds.width - LayoutTokens.Picker.badgeHorizontalMargin)
                ),
                y: min(
                    max(badgeY, LayoutTokens.Picker.badgeVerticalMargin),
                    max(LayoutTokens.Picker.badgeVerticalMargin, bounds.height - LayoutTokens.Picker.badgeVerticalMargin)
                )
            )
            .allowsHitTesting(false)
    }
}
