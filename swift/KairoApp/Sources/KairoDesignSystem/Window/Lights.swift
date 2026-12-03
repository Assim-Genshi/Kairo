import AppKit
import QuartzCore

/// Positions a window's three native traffic light buttons (close, miniaturize, zoom)
/// cleanly without a native toolbar, keeping them pinned to `LayoutTokens.TrafficLights`
/// whenever AppKit lays out the title bar again (resize, full screen, key focus, title change).
@MainActor
public final class Lights: NSObject {
    /// Where the close button's center goes, from the window's top-left.
    public static var centre: CGPoint {
        CGPoint(x: LayoutTokens.TrafficLights.centerX, y: LayoutTokens.TrafficLights.centerY)
    }

    private static var kept: [ObjectIdentifier: Lights] = [:]

    /// Starts looking after a window's traffic lights.
    public static func keep(
        _ window: NSWindow,
        centreX: @escaping (NSWindow) -> CGFloat = { _ in LayoutTokens.TrafficLights.centerX },
        centreY: @escaping (NSWindow) -> CGFloat = { _ in LayoutTokens.TrafficLights.centerY },
        vertical: @escaping (NSWindow) -> Bool = { _ in false },
        moved: @escaping () -> Void = {}
    ) {
        kept = kept.filter { $0.value.window != nil }
        guard kept[ObjectIdentifier(window)] == nil else { return }
        kept[ObjectIdentifier(window)] = Lights(
            window,
            centreX: centreX,
            centreY: centreY,
            vertical: vertical,
            moved: moved
        )
    }

    /// Stops observing and releases the stored tracker for a closing window.
    public static func release(_ window: NSWindow) {
        guard let lights = kept.removeValue(forKey: ObjectIdentifier(window)) else { return }
        lights.invalidate()
    }

    public static func refresh(_ window: NSWindow?) {
        guard let window else { return }
        kept[ObjectIdentifier(window)]?.place()
    }

    /// Puts the lights back only when something moved them.
    public static func refreshIfMoved(_ window: NSWindow?) {
        guard let window, let lights = kept[ObjectIdentifier(window)], lights.misplaced() else { return }
        lights.place()
    }

    /// Slides the lights horizontally with a spring animation.
    public static func setOffsetX(_ offsetX: CGFloat, animated: Bool, for window: NSWindow?) {
        guard let window else { return }
        kept[ObjectIdentifier(window)]?.setOffsetX(offsetX, animated: animated)
    }

    private weak var window: NSWindow?
    private let moved: () -> Void
    private let centreX: (NSWindow) -> CGFloat
    private let centreY: (NSWindow) -> CGFloat
    private let vertical: (NSWindow) -> Bool
    private var placing = false
    private let spacing: CGFloat
    private var observedViews = false
    private var titleObservation: NSKeyValueObservation?
    private var offsetX: CGFloat = 0

    private init(
        _ window: NSWindow,
        centreX: @escaping (NSWindow) -> CGFloat,
        centreY: @escaping (NSWindow) -> CGFloat,
        vertical: @escaping (NSWindow) -> Bool,
        moved: @escaping () -> Void
    ) {
        self.window = window
        self.centreX = centreX
        self.centreY = centreY
        self.vertical = vertical
        self.moved = moved
        self.spacing = LayoutTokens.TrafficLights.spacing
        super.init()

        let centre = NotificationCenter.default
        for name in [
            NSWindow.didResizeNotification,
            NSWindow.didEndLiveResizeNotification,
            NSWindow.didBecomeKeyNotification,
            NSWindow.didResignKeyNotification,
            NSWindow.didExitFullScreenNotification,
            NSWindow.didChangeScreenNotification,
        ] {
            centre.addObserver(self, selector: #selector(place), name: name, object: window)
        }

        // Title changes cause AppKit to relayout the title bar.
        titleObservation = window.observe(\.title, options: [.new]) { [weak self] _, _ in
            Task { @MainActor [weak self] in
                self?.place()
            }
        }

        observeViewsIfNeeded()
        place()
    }

    private func invalidate() {
        NotificationCenter.default.removeObserver(self)
        titleObservation?.invalidate()
        titleObservation = nil
    }

    private var buttons: [NSButton] {
        [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton].compactMap {
            window?.standardWindowButton($0)
        }
    }

    private func observeViewsIfNeeded() {
        guard !observedViews else { return }
        let buttons = self.buttons
        guard buttons.count == 3, let bar = buttons[0].superview, let container = bar.superview else { return }
        observedViews = true
        let centre = NotificationCenter.default
        for view in [container, bar] + buttons {
            view.postsFrameChangedNotifications = true
            centre.addObserver(self, selector: #selector(place), name: NSView.frameDidChangeNotification, object: view)
        }
    }

    /// Whether `place` would move anything.
    private func misplaced() -> Bool {
        guard !placing, let window, !window.styleMask.contains(.fullScreen) else { return false }
        let buttons = self.buttons
        guard buttons.count == 3, let bar = buttons[0].superview, let container = bar.superview else { return false }
        if container.frame.height != band(window) || container.frame.maxY != window.frame.height { return true }
        for (index, button) in buttons.enumerated() where button.frame.origin != offsetOrigin(of: button, at: index, in: bar, window) {
            return true
        }
        return false
    }

    /// How tall the title bar container is.
    private func band(_ window: NSWindow) -> CGFloat {
        vertical(window) ? LayoutTokens.TrafficLights.verticalBandHeight : LayoutTokens.TrafficLights.bandHeight
    }

    /// Where one button goes: along the row, or down the column.
    private func origin(of button: NSButton, at index: Int, in bar: NSView, _ window: NSWindow) -> NSPoint {
        let size = button.frame.size
        if vertical(window) {
            return NSPoint(
                x: centreX(window) - size.width / 2,
                y: bar.bounds.height - (LayoutTokens.TrafficLights.stackTop + CGFloat(index) * spacing) - size.height / 2
            )
        }
        return NSPoint(
            x: centreX(window) - size.width / 2 + CGFloat(index) * spacing,
            y: bar.bounds.height - centreY(window) - size.height / 2
        )
    }

    /// Where one button goes once the horizontal offset is applied.
    private func offsetOrigin(of button: NSButton, at index: Int, in bar: NSView, _ window: NSWindow) -> NSPoint {
        var origin = origin(of: button, at: index, in: bar, window)
        origin.x += offsetX
        return origin
    }

    /// Moves the lights to a new horizontal offset, optionally animating with a spring.
    private func setOffsetX(_ offsetX: CGFloat, animated: Bool) {
        guard offsetX != self.offsetX else { return }

        let previousOffset = self.offsetX
        let buttons = self.buttons
        let currentTranslations = buttons.map { button in
            (button.layer?.presentation()?.transform ?? CATransform3DIdentity).m41
        }

        self.offsetX = offsetX
        place()

        guard animated else { return }
        let delta = previousOffset - offsetX
        guard delta != 0 else { return }

        for (button, current) in zip(buttons, currentTranslations) {
            button.wantsLayer = true
            guard let layer = button.layer else { continue }

            let animation = CASpringAnimation(keyPath: "transform.translation.x")
            animation.fromValue = current + delta
            animation.toValue = 0
            animation.mass = 1
            animation.stiffness = pow(
                2 * .pi / AnimationTokens.trafficLightSlideDuration,
                2
            )
            animation.damping = 4 * .pi
                * (1 - AnimationTokens.trafficLightSlideBounce)
                / AnimationTokens.trafficLightSlideDuration
            animation.duration = animation.settlingDuration
            layer.add(animation, forKey: "trafficLightSlide")
        }
    }

    @objc public func place() {
        guard !placing, let window, !window.styleMask.contains(.fullScreen) else { return }
        let buttons = self.buttons
        guard buttons.count == 3, let bar = buttons[0].superview, let container = bar.superview else { return }
        placing = true
        defer { placing = false }

        observeViewsIfNeeded()

        // Size the container so the buttons have ample room to sit lower.
        let height = band(window)
        var frame = container.frame
        if frame.height != height || frame.maxY != window.frame.height {
            frame.size.height = height
            frame.origin.y = window.frame.height - height
            container.frame = frame
        }

        if bar.frame != container.bounds {
            bar.frame = container.bounds
        }

        for (index, button) in buttons.enumerated() {
            let origin = offsetOrigin(of: button, at: index, in: bar, window)
            if button.frame.origin != origin {
                button.setFrameOrigin(origin)
            }
        }
        moved()
    }
}
