import Foundation

/// Abstraction over multi-display overlay window presentation so `CaptureSelectionCoordinator`
/// can be unit-tested without creating AppKit windows.
@MainActor
public protocol PickerOverlayPresenting: AnyObject {
    func showWindowPicker(
        model: WindowPickerModel,
        onSelect: @escaping (PickedWindow) -> Void,
        onCancel: @escaping () -> Void
    )
    func showAreaPicker(
        model: AreaSelectionModel,
        onConfirm: @escaping (AreaSelection) -> Void,
        onCancel: @escaping () -> Void
    )
    func dismissOverlays()
}
