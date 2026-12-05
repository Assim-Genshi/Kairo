import SwiftUI

private struct KairoCanvasDotsEnvironmentKey: EnvironmentKey {
    static let defaultValue: Bool = true
}

public extension EnvironmentValues {
    /// Global Kairo backdrop option controlling whether `KairoCanvasBackground` renders its dot grid.
    var kairoShowsCanvasDots: Bool {
        get { self[KairoCanvasDotsEnvironmentKey.self] }
        set { self[KairoCanvasDotsEnvironmentKey.self] = newValue }
    }
}

public extension View {
    /// Sets Kairo's global canvas dot grid option for descendant components.
    func kairoCanvasDots(_ showsDots: Bool) -> some View {
        environment(\.kairoShowsCanvasDots, showsDots)
    }
}
