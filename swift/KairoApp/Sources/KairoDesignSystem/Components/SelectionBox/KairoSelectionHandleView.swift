import SwiftUI

/// Shared corner resize handle rendered on all interactive selection boxes
/// (screen area capture picker, editor privacy masks, and crop modal).
/// Restyle this single component to update selection handles across the entire app.
public struct KairoSelectionHandleView: View {
    public let corner: KairoSelectionHandleCorner
    public let position: CGPoint
    public let accentColor: Color
    public let fillColor: Color

    public init(
        corner: KairoSelectionHandleCorner = .bottomLeft,
        position: CGPoint,
        accentColor: Color = ColorTokens.accentPrimary,
        fillColor: Color = ColorTokens.pickerSelectionBorder
    ) {
        self.corner = corner
        self.position = position
        self.accentColor = accentColor
        self.fillColor = fillColor
    }

    public var body: some View {
        let size = LayoutTokens.Picker.cornerHandleSize
        KairoSelectionHandleShape()
            .fill(accentColor)
            .shadow(
                color: ColorTokens.shadowControl,
                radius: ShadowTokens.controlBlur,
                y: ShadowTokens.controlOffsetY
            )
            .frame(width: size, height: size)
            .rotationEffect(corner.handleRotation)
            .position(corner.handleCenter(at: position, handleSize: size))
            .allowsHitTesting(false)
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoSelectionHandleView") {
    let rect = CGRect(x: 40, y: 40, width: 180, height: 120)
    ZStack(alignment: .topLeading) {
        RoundedRectangle(cornerRadius: LayoutTokens.Picker.areaSelectionCornerRadius, style: .continuous)
            .strokeBorder(ColorTokens.pickerSelectionBorder, lineWidth: LayoutTokens.Picker.selectionStrokeWidth)
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)

        ForEach(KairoSelectionHandleCorner.allCases, id: \.self) { corner in
            KairoSelectionHandleView(corner: corner, position: corner.point(in: rect))
        }
    }
    .frame(width: 260, height: 200)
    .background(ColorTokens.pickerDim)
}
#endif
