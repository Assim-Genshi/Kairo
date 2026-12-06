import AppKit
import CoreGraphics
import SwiftUI

/// Canvas window backdrop that supports Kairo's global Translucent setting
/// (`@Environment(\.kairoIsTranslucent)`) and optional dot grid
/// (`@Environment(\.kairoShowsCanvasDots)`).
///
/// Renders a native `.behindWindow` blur material when translucent is enabled, tinted with
/// `ColorTokens.editorStageBackground`, and optionally topped with a subtle uniform dot grid.
public struct KairoCanvasBackground: View {
    @Environment(\.kairoIsTranslucent) private var isTranslucent
    @Environment(\.kairoShowsCanvasDots) private var showsDots
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init() {}

    public var body: some View {
        ZStack {
            if isTranslucent {
                VisualEffectBackground(
                    material: .underWindowBackground,
                    blendingMode: .behindWindow,
                    state: .active
                )
                .allowsHitTesting(false)
                .transition(.opacity)
            }

            ColorTokens.editorStageBackground
                .opacity(isTranslucent ? TranslucentStyleTokens.tintValue : 1.0)

            if showsDots {
                KairoCanvasDotGridLayer()
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isTranslucent)
        .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: showsDots)
        .allowsHitTesting(false)
    }
}

private struct KairoCanvasDotGridLayer: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        if let tile = KairoCanvasDotTileCache.tile(for: colorScheme) {
            Rectangle()
                .fill(ImagePaint(image: Image(decorative: tile, scale: KairoCanvasDotTileCache.tileScale)))
                .allowsHitTesting(false)
        }
    }
}

@MainActor
private enum KairoCanvasDotTileCache {
    static let tileScale: CGFloat = 2.0
    private static var cache: [ColorScheme: CGImage] = [:]

    static func tile(for colorScheme: ColorScheme) -> CGImage? {
        if let cached = cache[colorScheme] {
            return cached
        }
        let spacing = LayoutTokens.CanvasBackground.dotSpacing
        let dotSize = LayoutTokens.CanvasBackground.dotSize
        guard spacing > 0, dotSize > 0 else { return nil }

        let pixelSide = max(1, Int((spacing * tileScale).rounded()))
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        guard let ctx = CGContext(
            data: nil,
            width: pixelSide,
            height: pixelSide,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            return nil
        }

        let appearanceName: NSAppearance.Name = colorScheme == .dark ? .darkAqua : .aqua
        let dotColor: CGColor = {
            if let appearance = NSAppearance(named: appearanceName) {
                var resolved: CGColor = NSColor.labelColor.withAlphaComponent(0.14).cgColor
                appearance.performAsCurrentDrawingAppearance {
                    resolved = NSColor(ColorTokens.canvasDot).cgColor
                }
                return resolved
            }
            return NSColor(ColorTokens.canvasDot).cgColor
        }()

        ctx.clear(CGRect(x: 0, y: 0, width: pixelSide, height: pixelSide))
        ctx.scaleBy(x: tileScale, y: tileScale)
        ctx.setFillColor(dotColor)
        let origin = (spacing - dotSize) * 0.5
        ctx.fillEllipse(in: CGRect(x: origin, y: origin, width: dotSize, height: dotSize))

        guard let image = ctx.makeImage() else { return nil }
        cache[colorScheme] = image
        return image
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoCanvasBackground") {
    KairoCanvasBackground()
        .frame(width: 480, height: 320)
}
#endif
