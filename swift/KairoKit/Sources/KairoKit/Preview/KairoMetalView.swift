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
/// for zero-copy GPU frame presentation.
public final class KairoMetalNSView: NSView {
    private var metalSurface: OpaquePointer?
    private var lastPixelSize: (UInt32, UInt32) = (0, 0)
    public var source: KairoMetalSource = .none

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
        metalLayer.isOpaque = false
        return metalLayer
    }

    deinit {
        if let surface = metalSurface {
            kairo_metal_surface_destroy(surface)
            metalSurface = nil
        }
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
        metalLayer.contentsScale = scale
        let (w, h) = backingPixelSize()
        metalLayer.drawableSize = CGSize(width: CGFloat(w), height: CGFloat(h))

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

    public override func layout() {
        super.layout()
        renderNow()
    }

    public override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        renderNow()
    }

    @discardableResult
    public func renderNow() -> Bool {
        guard bounds.width >= 1, bounds.height >= 1 else { return false }
        guard let surface = ensureSurface() else { return false }
        switch source {
        case .none:
            return false
        case .editor(let id, let ms):
            return kairo_metal_surface_render_editor(surface, id, ms)
        case .live(let id):
            return kairo_metal_surface_render_live(surface, id)
        }
    }
}

/// SwiftUI view wrapping `KairoMetalNSView`.
public struct KairoMetalView: NSViewRepresentable {
    public var source: KairoMetalSource

    public init(source: KairoMetalSource) {
        self.source = source
    }

    public func makeNSView(context: Context) -> KairoMetalNSView {
        let view = KairoMetalNSView(frame: .zero)
        view.source = source
        return view
    }

    public func updateNSView(_ nsView: KairoMetalNSView, context: Context) {
        nsView.source = source
        nsView.renderNow()
    }
}
