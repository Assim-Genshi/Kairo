import AppKit
import SwiftUI

/// Manages presentation, screen centering, and dismissal of Kairo's onboarding tour panel.
@MainActor
public final class TourWindowController: NSObject {
    private var panel: TourPanel?

    public override init() {
        super.init()
    }

    public var isPresented: Bool {
        panel?.isVisible ?? false
    }

    /// Presents a `TourSlideshowView` directly inside a centered `TourPanel`.
    public func present(
        pages: [TourPage],
        width: CGFloat = LayoutTokens.Tour.windowWidth,
        height: CGFloat = LayoutTokens.Tour.windowHeight,
        appIconVariant: KairoAppIconVariant = .light,
        backButtonTitle: String = "Back",
        continueButtonTitle: String = "Continue",
        finishButtonTitle: String = "Get Started",
        onFinish: @escaping () -> Void,
        onClose: @escaping () -> Void
    ) {
        present(width: width, height: height, onClose: onClose) { [weak self] in
            TourSlideshowView(
                pages: pages,
                width: width,
                height: height,
                appIconVariant: appIconVariant,
                backButtonTitle: backButtonTitle,
                continueButtonTitle: continueButtonTitle,
                finishButtonTitle: finishButtonTitle,
                onFinish: {
                    onFinish()
                    self?.close()
                },
                onClose: {
                    onClose()
                    self?.close()
                }
            )
        }
    }

    /// Presents custom SwiftUI content (such as a `TourSlideshowView` bound to live theme settings)
    /// inside a centered `TourPanel`.
    public func present<Content: View>(
        width: CGFloat = LayoutTokens.Tour.windowWidth,
        height: CGFloat = LayoutTokens.Tour.windowHeight,
        onClose: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        if let existingPanel = panel {
            NSApp.activate(ignoringOtherApps: true)
            existingPanel.makeKeyAndOrderFront(nil)
            return
        }

        let size = NSSize(width: width, height: height)
        let hostingView = NSHostingView(rootView: content())
        hostingView.sizingOptions = []
        hostingView.frame = NSRect(origin: .zero, size: size)

        let panel = TourPanel(contentRect: NSRect(origin: .zero, size: size))
        panel.contentView = hostingView
        panel.setContentSize(size)
        panel.onCancel = { [weak self] in
            onClose()
            self?.close()
        }

        if let screen = NSScreen.main ?? NSScreen.screens.first {
            let visible = screen.visibleFrame
            let x = visible.midX - (width / 2)
            let y = visible.midY - (height / 2)
            panel.setFrameOrigin(NSPoint(x: x.rounded(), y: y.rounded()))
        } else {
            panel.center()
        }

        self.panel = panel
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        panel.invalidateShadow()
    }

    public func close() {
        guard let panel else { return }
        panel.onCancel = nil
        panel.orderOut(nil)
        self.panel = nil
    }
}
