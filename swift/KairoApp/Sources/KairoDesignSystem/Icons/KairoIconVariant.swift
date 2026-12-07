import Foundation

/// Visual variant of Kairo's locally baked Kubai Line icons.
/// Raw values match upstream `KubaiLineVariant` so persisted user settings remain compatible.
public enum KairoIconVariant: String, CaseIterable, Hashable, Sendable {
    /// Lines in one colour.
    case outline
    /// Inner and key parts in a lighter tone under the primary strokes.
    case lineDuo = "line-duo"
    /// Closed shapes filled with details knocked out.
    case fill
    /// Primary lines over lighter tinted fills.
    case solidTint = "solid-tint"
}

/// Compatibility alias preserving existing references to `KubaiLineVariant`.
public typealias KubaiLineVariant = KairoIconVariant
