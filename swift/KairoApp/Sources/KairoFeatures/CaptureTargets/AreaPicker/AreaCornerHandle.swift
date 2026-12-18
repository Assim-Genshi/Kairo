import SwiftUI
import KairoDesignSystem

/// Custom L-bracket corner resize handle rendered at each corner of an active area selection.
/// Delegates directly to `KairoSelectionHandleView` so handle styling stays global.
struct AreaCornerHandle: View {
    let corner: AreaCorner
    let position: CGPoint

    var body: some View {
        KairoSelectionHandleView(corner: corner, position: position)
    }
}
