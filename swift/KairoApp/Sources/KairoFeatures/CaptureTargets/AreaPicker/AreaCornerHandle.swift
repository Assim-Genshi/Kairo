import SwiftUI
import KairoDesignSystem

/// Corner resize handle dot rendered at each corner of an active area selection.
/// Delegates directly to `KairoSelectionHandleView` so handle styling stays global.
struct AreaCornerHandle: View {
    let position: CGPoint

    var body: some View {
        KairoSelectionHandleView(position: position)
    }
}
