import SwiftUI

/// Shared corner resize handle rendered on all interactive selection boxes
/// (screen area capture picker, editor privacy masks, and crop modal).
/// Restyle this single component to update selection handles across the entire app.
public struct KairoSelectionHandleView: View {
    public let position: CGPoint
    public let accentColor: Color
    public let fillColor: Color

    public init(
        position: CGPoint,
        accentColor: Color = ColorTokens.accentPrimary,
        fillColor: Color = ColorTokens.pickerSelectionBorder
    ) {
        self.position = position
        self.accentColor = accentColor
        self.fillColor = fillColor
    }

    public var body: some View {
        Circle()
            .fill(fillColor)
            .overlay {
                Circle()
                    .strokeBorder(accentColor, lineWidth: LayoutTokens.Picker.selectionStrokeWidth)
            }
            .frame(
                width: LayoutTokens.Picker.cornerHandleSize,
                height: LayoutTokens.Picker.cornerHandleSize
            )
            .position(position)
            .allowsHitTesting(false)
    }
}
