import AppKit
import SwiftUI
import KairoDesignSystem

/// Owns the lifecycle and bottom-center screen positioning of the floating recording toolbar panel.
@MainActor
public final class RecordingToolbarPanelController {
    private let model: RecordingToolbarModel
    private let panel: FloatingToolbarPanel
    private let visibilityState: ToolbarVisibilityState

    public init(visibilityState: ToolbarVisibilityState) {
        self.visibilityState = visibilityState
        let model = RecordingToolbarModel {
            visibilityState.hide()
        }
        self.model = model

        let hostingView = NSHostingView(rootView: RecordingToolbarView(model: model))
        let fittingSize = hostingView.fittingSize
        let panel = FloatingToolbarPanel(contentRect: NSRect(origin: .zero, size: fittingSize))
        panel.contentView = hostingView
        self.panel = panel

        visibilityState.bind { [weak self] isVisible in
            self?.applyVisibility(isVisible)
        }
    }

    public func show() {
        visibilityState.show()
    }

    public func close() {
        visibilityState.hide()
    }

    private func applyVisibility(_ isVisible: Bool) {
        if isVisible {
            positionAtBottomCenter()
            panel.orderFrontRegardless()
        } else {
            panel.orderOut(nil)
        }
    }

    private func positionAtBottomCenter() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        if let hostingView = panel.contentView {
            let size = hostingView.fittingSize
            if size.width > 0, size.height > 0 {
                panel.setContentSize(size)
            }
        }
        let visible = screen.visibleFrame
        let size = panel.frame.size
        let x = visible.midX - (size.width / 2)
        let y = visible.minY + SpacingTokens.Screen.toolbarBottomOffset - SpacingTokens.Screen.shadowCanvasPadding
        panel.setFrameOrigin(NSPoint(x: x.rounded(), y: y.rounded()))
    }
}
