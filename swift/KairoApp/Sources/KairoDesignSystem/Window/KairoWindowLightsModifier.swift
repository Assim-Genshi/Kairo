import AppKit
import SwiftUI

private final class KairoWindowLightsNSView: NSView {
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let window {
            Lights.keep(window)
        }
    }
}

private struct KairoWindowLightsRepresentable: NSViewRepresentable {
    func makeNSView(context: Context) -> KairoWindowLightsNSView {
        KairoWindowLightsNSView()
    }

    func updateNSView(_ nsView: KairoWindowLightsNSView, context: Context) {
        if let window = nsView.window {
            Lights.keep(window)
        }
    }
}

/// Keeps the host `NSWindow`'s native traffic light buttons pinned to `LayoutTokens.TrafficLights`.
public struct KairoWindowLightsModifier: ViewModifier {
    public init() {}

    public func body(content: Content) -> some View {
        content
            .background(KairoWindowLightsRepresentable())
    }
}

public extension View {
    /// Attaches `Lights` positioning to the hosting window.
    func kairoManageTrafficLights() -> some View {
        modifier(KairoWindowLightsModifier())
    }
}
