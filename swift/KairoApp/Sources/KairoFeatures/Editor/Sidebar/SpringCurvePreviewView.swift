import SwiftUI
import KairoDesignSystem
import KairoKit

/// Real-time spring step-response visualization matching Rust's semi-implicit Euler integrator.
public struct SpringCurvePreviewView: View {
    private let config: KairoSpringConfig

    public init(config: KairoSpringConfig) {
        self.config = config
    }

    public var body: some View {
        let samples = config.sampleStepResponse(samples: 64, durationMs: 900)

        Canvas { context, size in
            let padY: CGFloat = 8
            let padX: CGFloat = 6
            let w = max(1, size.width - padX * 2)
            let h = max(1, size.height - padY * 2)

            // Target reference line at y = 1.0 (mapped slightly below top to show overshoot)
            let maxYVal = max(1.18, (samples.max() ?? 1.0) + 0.08)
            func point(index: Int, val: Double) -> CGPoint {
                let x = padX + (CGFloat(index) / CGFloat(max(1, samples.count - 1))) * w
                let normY = CGFloat(val / maxYVal)
                let y = padY + (1.0 - normY) * h
                return CGPoint(x: x, y: y)
            }

            let targetY = point(index: 0, val: 1.0).y
            var refPath = Path()
            refPath.move(to: CGPoint(x: padX, y: targetY))
            refPath.addLine(to: CGPoint(x: size.width - padX, y: targetY))
            context.stroke(
                refPath,
                with: .color(ColorTokens.borderPrimary),
                style: StrokeStyle(lineWidth: 1, dash: [3, 3])
            )

            var curve = Path()
            for (idx, val) in samples.enumerated() {
                let pt = point(index: idx, val: val)
                if idx == 0 {
                    curve.move(to: pt)
                } else {
                    curve.addLine(to: pt)
                }
            }
            context.stroke(
                curve,
                with: .color(ColorTokens.accentPrimary),
                style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
            )
        }
        .frame(height: LayoutTokens.Editor.springCurveHeight)
        .background(ColorTokens.secondary)
        .clipShape(.rect(cornerRadius: RadiusTokens.sm, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: RadiusTokens.sm, style: .continuous)
                .strokeBorder(ColorTokens.borderPrimary, lineWidth: BorderTokens.hairlineBorder)
        }
    }
}
