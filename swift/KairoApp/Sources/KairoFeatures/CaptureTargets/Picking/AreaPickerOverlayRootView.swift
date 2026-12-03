import SwiftUI
import KairoDesignSystem

/// Connects `ThemeSettingsModel.isTranslucent` into `AreaPickerOverlayView`.
struct AreaPickerOverlayRootView: View {
    let displayID: UInt32
    let model: AreaSelectionModel
    let themeModel: ThemeSettingsModel
    let onConfirm: (AreaSelection) -> Void
    let onCancel: () -> Void

    var body: some View {
        AreaPickerOverlayView(
            displayID: displayID,
            model: model,
            onConfirm: onConfirm,
            onCancel: onCancel
        )
        .kairoTranslucent(themeModel.isTranslucent)
        .kairoIconVariant(themeModel.iconVariant)
    }
}
