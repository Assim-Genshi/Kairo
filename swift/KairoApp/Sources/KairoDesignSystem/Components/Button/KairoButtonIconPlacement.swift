import Foundation

/// Controls whether a labeled `KairoButton` places its icon before or after the title.
public enum KairoButtonIconPlacement: Hashable, Sendable {
    /// Icon appears before the title (`[icon] Title`).
    case leading
    /// Icon appears after the title (`Title [icon]`).
    case trailing
}
