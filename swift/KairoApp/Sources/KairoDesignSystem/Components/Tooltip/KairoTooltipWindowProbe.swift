import AppKit
import SwiftUI

/// Reports the frame of `KairoTooltipHostView` in window coordinates so anchors
/// and the host compare positions in a single shared coordinate space.
struct KairoTooltipWindowProbe: NSViewRepresentable {
    /// Called with the frame in window coordinates (bottom-left origin) and the
    /// owning window number.
    let onChange: @MainActor (CGRect, Int) -> Void

    func makeNSView(context: Context) -> ProbeView {
        let view = ProbeView()
        view.onChange = onChange
        return view
    }

    func updateNSView(_ nsView: ProbeView, context: Context) {
        nsView.onChange = onChange
        nsView.report()
    }

    final class ProbeView: NSView {
        var onChange: (@MainActor (CGRect, Int) -> Void)?
        private var lastReported: (rect: CGRect, windowNumber: Int)?

        override func hitTest(_ point: NSPoint) -> NSView? {
            nil
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            report()

            DispatchQueue.main.async { [weak self] in
                MainActor.assumeIsolated {
                    self?.report()
                }
            }
        }

        override func setFrameSize(_ newSize: NSSize) {
            super.setFrameSize(newSize)
            report()
        }

        override func setFrameOrigin(_ newOrigin: NSPoint) {
            super.setFrameOrigin(newOrigin)
            report()
        }

        override func setBoundsSize(_ newSize: NSSize) {
            super.setBoundsSize(newSize)
            report()
        }

        override func layout() {
            super.layout()
            report()
        }

        func report() {
            guard let window, !bounds.isEmpty else { return }

            let rect = convert(bounds, to: nil)
            let windowNumber = window.windowNumber

            if let lastReported,
               lastReported.rect == rect,
               lastReported.windowNumber == windowNumber {
                return
            }

            lastReported = (rect, windowNumber)

            DispatchQueue.main.async { [weak self] in
                MainActor.assumeIsolated {
                    self?.onChange?(rect, windowNumber)
                }
            }
        }
    }
}
