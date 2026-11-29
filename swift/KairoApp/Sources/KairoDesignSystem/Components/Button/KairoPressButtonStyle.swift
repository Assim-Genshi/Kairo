import SwiftUI

/// Reusable press-scale `ButtonStyle` without SwiftUI's default `.plain` press opacity dimming.
/// Set `isPressEnabled` to `false` to disable press feedback (e.g. on an already-selected tab).
public struct KairoPressButtonStyle: ButtonStyle {
    public let isPressEnabled: Bool
    public let dimsWhenDisabled: Bool

    public init(isPressEnabled: Bool = true, dimsWhenDisabled: Bool = true) {
        self.isPressEnabled = isPressEnabled
        self.dimsWhenDisabled = dimsWhenDisabled
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .kairoPressFeedback(
                isPressed: isPressEnabled && configuration.isPressed,
                dimsWhenDisabled: dimsWhenDisabled
            )
    }
}
