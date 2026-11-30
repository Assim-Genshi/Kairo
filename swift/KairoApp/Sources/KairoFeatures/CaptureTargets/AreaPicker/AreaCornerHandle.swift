import SwiftUI
import KairoDesignSystem

/// Corner resize handle dot rendered at each corner of an active area selection.
struct AreaCornerHandle: View {
    let position: CGPoint

    var body: some View {
        Circle()
            .fill(ColorTokens.pickerSelectionBorder)
            .overlay {
                Circle()
                    .strokeBorder(ColorTokens.accentPrimary, lineWidth: LayoutTokens.Picker.selectionStrokeWidth)
            }
            .frame(
                width: LayoutTokens.Picker.cornerHandleSize,
                height: LayoutTokens.Picker.cornerHandleSize
            )
            .position(position)
            .allowsHitTesting(false)
    }
}
