import KubaiIcons
import SwiftUI

private struct KairoIconVariantEnvironmentKey: EnvironmentKey {
    static let defaultValue: KubaiLineVariant = .fill
}

public extension EnvironmentValues {
    /// Global Kubai Line icon variant applied by `KairoIconView`.
    var kairoIconVariant: KubaiLineVariant {
        get { self[KairoIconVariantEnvironmentKey.self] }
        set { self[KairoIconVariantEnvironmentKey.self] = newValue }
    }
}

public extension View {
    /// Sets Kairo's global Kubai Line icon variant for descendant icon views.
    func kairoIconVariant(_ variant: KubaiLineVariant) -> some View {
        environment(\.kairoIconVariant, variant)
    }
}
