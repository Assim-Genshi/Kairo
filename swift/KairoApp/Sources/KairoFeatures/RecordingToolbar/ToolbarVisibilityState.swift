import Foundation
import Observation

/// Centralized state controlling whether the floating recording toolbar is visible or hidden.
@Observable
@MainActor
public final class ToolbarVisibilityState {
    public private(set) var isVisible: Bool

    @ObservationIgnored
    private var onVisibilityChange: ((Bool) -> Void)?

    public init(
        isVisible: Bool = true,
        onVisibilityChange: ((Bool) -> Void)? = nil
    ) {
        self.isVisible = isVisible
        self.onVisibilityChange = onVisibilityChange
    }

    public func bind(onVisibilityChange: @escaping (Bool) -> Void) {
        self.onVisibilityChange = onVisibilityChange
        onVisibilityChange(isVisible)
    }

    public func show() {
        setVisible(true)
    }

    public func hide() {
        setVisible(false)
    }

    public func toggle() {
        setVisible(!isVisible)
    }

    public func setVisible(_ visible: Bool) {
        guard isVisible != visible else { return }
        isVisible = visible
        onVisibilityChange?(visible)
    }
}
