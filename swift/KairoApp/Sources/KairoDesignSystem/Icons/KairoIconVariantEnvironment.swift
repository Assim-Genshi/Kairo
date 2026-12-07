import SwiftUI

private struct KairoIconVariantEnvironmentKey: EnvironmentKey {
    static let defaultValue: KairoIconVariant = .fill
}

public extension EnvironmentValues {
    /// Global Kubai Line icon variant applied by `KairoIconView`.
    var kairoIconVariant: KairoIconVariant {
        get { self[KairoIconVariantEnvironmentKey.self] }
        set { self[KairoIconVariantEnvironmentKey.self] = newValue }
    }
}

public extension View {
    /// Sets Kairo's global Kubai Line icon variant for descendant icon views.
    func kairoIconVariant(_ variant: KairoIconVariant) -> some View {
        environment(\.kairoIconVariant, variant)
    }
}
