import SwiftUI
import KairoDesignSystem

/// Connects `ThemeSettingsModel.isTranslucent` into `WindowPickerOverlayView`.
struct WindowPickerOverlayRootView: View {
    let displayID: UInt32
    let model: WindowPickerModel
    let themeModel: ThemeSettingsModel
    let onSelect: (PickedWindow) -> Void
    let onCancel: () -> Void

    var body: some View {
        WindowPickerOverlayView(
            displayID: displayID,
            model: model,
            onSelect: onSelect,
            onCancel: onCancel
        )
        .kairoTranslucent(themeModel.isTranslucent)
        .kairoIconVariant(themeModel.iconVariant)
    }
}
