import SwiftUI

private struct KairoTranslucentEnvironmentKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

public extension EnvironmentValues {
    /// Global Kairo surface style option enabling translucent tinted backdrops with blur.
    var kairoIsTranslucent: Bool {
        get { self[KairoTranslucentEnvironmentKey.self] }
        set { self[KairoTranslucentEnvironmentKey.self] = newValue }
    }
}

public extension View {
    /// Sets Kairo's global translucent style option for descendant components.
    func kairoTranslucent(_ isTranslucent: Bool) -> some View {
        environment(\.kairoIsTranslucent, isTranslucent)
    }
}
