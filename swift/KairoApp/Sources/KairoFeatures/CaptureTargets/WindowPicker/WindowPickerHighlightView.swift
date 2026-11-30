import SwiftUI
import KairoDesignSystem

/// Accent border, wash, and floating title pill rendered over the hovered candidate window.
struct WindowPickerHighlightView: View {
    let window: PickableWindow

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: LayoutTokens.Picker.windowOutlineRadius, style: .continuous)
                .fill(ColorTokens.pickerHighlightFill)
                .overlay {
                    RoundedRectangle(cornerRadius: LayoutTokens.Picker.windowOutlineRadius, style: .continuous)
                        .strokeBorder(
                            ColorTokens.accentPrimary,
                            lineWidth: LayoutTokens.Picker.highlightStrokeWidth
                        )
                }

            KairoHintPill(
                window.pickedWindow.displayLabel,
                icon: .appWindowMac,
                tone: .accent
            )
            .padding(SpacingTokens.md)
        }
        .frame(width: window.rect.width, height: window.rect.height)
        .position(x: window.rect.midX, y: window.rect.midY)
        .allowsHitTesting(false)
    }
}
