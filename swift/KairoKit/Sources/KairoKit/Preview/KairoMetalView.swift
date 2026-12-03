import AppKit
import QuartzCore
import SwiftUI
import kairo_coreFFI

/// Target rendered by `KairoMetalView`: either an open editor timeline or a live setup capture stream.
public enum KairoMetalSource: Equatable {
    case none
    case editor(surfaceId: UInt64, playbackMs: Double)
    case live(surfaceId: UInt64)
}

/// `NSView` backed by a `CAMetalLayer` attached directly to Kairo's shared `wgpu` Metal device
/// for zero-copy GPU frame presentation. Drives live playback with `CADisplayLink` so 60fps
/// video frames render directly on Metal without invalidating the SwiftUI view hierarchy.
public final class KairoMetalNSView: NSView {
    private var metalSurface: OpaquePointer?
    private var lastPixelSize: (UInt32, UInt32) = (0, 0)
    private var activeDisplayLink: CADisplayLink?
    private var displayLinkActive: Bool = false
    public private(set) var hasRenderedCurrentSource: Bool = false

    public var source: KairoMetalSource = .none {
        didSet {
            if !Self.sameSurface(oldValue, source) {
                hasRenderedCurrentSource = false
            }
        }
    }
    public var playheadProvider: (() -> Double)?
    public var onFirstFrameRendered: (() -> Void)?

    public var isDisplayLinkEnabled: Bool = false {
        didSet {
            guard isDisplayLinkEnabled != oldValue else { return }
            updateDisplayLink()
        }
    }

    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layerContentsRedrawPolicy = .duringViewResize
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override func makeBackingLayer() -> CALayer {
        let metalLayer = CAMetalLayer()
        metalLayer.pixelFormat = .bgra8Unorm
        metalLayer.framebufferOnly = true
        metalLayer.isOpaque = true
        return metalLayer
    }

    deinit {
        stopDisplayLink()
        if let surface = metalSurface {
            kairo_metal_surface_destroy(surface)
            metalSurface = nil
        }
    }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateDisplayLink()
        if window != nil {
            renderIfGeometryChangedOrNeeded()
            DispatchQueue.main.async { [weak self] in
                self?.renderIfGeometryChangedOrNeeded()
            }
        }
    }

    private static func sameSurface(_ lhs: KairoMetalSource, _ rhs: KairoMetalSource) -> Bool {
        switch (lhs, rhs) {
        case (.none, .none):
            return true
        case (.editor(let a, _), .editor(let b, _)):
            return a == b
        case (.live(let a), .live(let b)):
            return a == b
        default:
            return false
        }
    }

    private func updateDisplayLink() {
        if isDisplayLinkEnabled, window != nil {
            startDisplayLink()
        } else {
            stopDisplayLink()
        }
    }

    private func startDisplayLink() {
        guard !displayLinkActive else { return }
        let link = displayLink(target: self, selector: #selector(handleDisplayLink))
        link.add(to: .main, forMode: .common)
        activeDisplayLink = link
        displayLinkActive = true
    }

    private func stopDisplayLink() {
        activeDisplayLink?.invalidate()
        activeDisplayLink = nil
        displayLinkActive = false
    }

    @objc private func handleDisplayLink() {
        renderNow(useLivePlayhead: true)
    }

    private func backingPixelSize() -> (UInt32, UInt32) {
        let scale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2.0
        let w = max(1, UInt32((bounds.width * scale).rounded()))
        let h = max(1, UInt32((bounds.height * scale).rounded()))
        return (w, h)
    }

    private func ensureSurface() -> OpaquePointer? {
        guard let metalLayer = layer as? CAMetalLayer else { return nil }
        let scale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2.0
        if metalLayer.contentsScale != scale {
            metalLayer.contentsScale = scale
        }
        let (w, h) = backingPixelSize()
        let desiredDrawableSize = CGSize(width: CGFloat(w), height: CGFloat(h))
        if metalLayer.drawableSize != desiredDrawableSize {
            metalLayer.drawableSize = desiredDrawableSize
        }

        if metalSurface == nil {
            let rawLayer = Unmanaged.passUnretained(metalLayer).toOpaque()
            metalSurface = kairo_metal_surface_create(rawLayer, w, h)
            lastPixelSize = (w, h)
        } else if lastPixelSize != (w, h) {
            _ = kairo_metal_surface_resize(metalSurface, w, h)
            lastPixelSize = (w, h)
        }
        return metalSurface
    }

    public override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        renderIfGeometryChangedOrNeeded()
    }

    public override func layout() {
        super.layout()
        renderIfGeometryChangedOrNeeded()
    }

    public override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        renderIfGeometryChangedOrNeeded()
    }

    private func renderIfGeometryChangedOrNeeded() {
        guard window != nil, bounds.width >= 1, bounds.height >= 1 else { return }
        let currentSize = backingPixelSize()
        if !hasRenderedCurrentSource || currentSize != lastPixelSize {
            renderNow(useLivePlayhead: isDisplayLinkEnabled)
        }
    }

    @discardableResult
    public func renderNow(useLivePlayhead: Bool = false) -> Bool {
        guard bounds.width >= 1, bounds.height >= 1 else { return false }
        guard let surface = ensureSurface() else { return false }
        let rendered: Bool
        switch source {
        case .none:
            return false
        case .editor(let id, let ms):
            let playbackMs = useLivePlayhead ? (playheadProvider?() ?? ms) : ms
            rendered = kairo_metal_surface_render_editor(surface, id, playbackMs)
        case .live(let id):
            rendered = kairo_metal_surface_render_live(surface, id)
        }
        if rendered, !hasRenderedCurrentSource {
            hasRenderedCurrentSource = true
            let callback = onFirstFrameRendered
            if let callback {
                DispatchQueue.main.async {
                    callback()
                }
            }
        }
        return rendered
    }
}

/// SwiftUI view wrapping `KairoMetalNSView`.
public struct KairoMetalView: NSViewRepresentable {
    public var source: KairoMetalSource
    public var isPlaying: Bool
    public var revision: UInt64
    public var playheadProvider: (() -> Double)?
    public var onFirstFrameRendered: (() -> Void)?

    public init(
        source: KairoMetalSource,
        isPlaying: Bool = false,
        revision: UInt64 = 0,
        playheadProvider: (() -> Double)? = nil,
        onFirstFrameRendered: (() -> Void)? = nil
    ) {
        self.source = source
        self.isPlaying = isPlaying
        self.revision = revision
        self.playheadProvider = playheadProvider
        self.onFirstFrameRendered = onFirstFrameRendered
    }

    public func makeNSView(context: Context) -> KairoMetalNSView {
        let view = KairoMetalNSView(frame: .zero)
        view.source = source
        view.playheadProvider = playheadProvider
        view.onFirstFrameRendered = onFirstFrameRendered
        view.isDisplayLinkEnabled = isPlaying
        return view
    }

    public func updateNSView(_ nsView: KairoMetalNSView, context: Context) {
        let sourceChanged = nsView.source != source
        let revisionChanged = context.coordinator.lastRevision != revision
        context.coordinator.lastRevision = revision

        nsView.source = source
        nsView.playheadProvider = playheadProvider
        nsView.onFirstFrameRendered = onFirstFrameRendered
        nsView.isDisplayLinkEnabled = isPlaying

        if sourceChanged || revisionChanged || (!isPlaying && !nsView.hasRenderedCurrentSource) {
            nsView.renderNow(useLivePlayhead: isPlaying)
        }
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    public final class Coordinator {
        var lastRevision: UInt64 = 0
    }
}
