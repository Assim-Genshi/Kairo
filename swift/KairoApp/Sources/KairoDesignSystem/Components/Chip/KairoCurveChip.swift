import SwiftUI

/// Spring/motion curve chip variant backed by `KairoChipCore` (e.g. cursor smoothing & camera spring).
/// Draws the normalized response curve inside a 1:1 tile using `ColorTokens.accentPrimary`
/// with `.outside` title below the tile.
public struct KairoCurveChip: View {
    private let title: String
    private let samples: [Double]
    private let ratio: KairoChipRatio
    private let titlePlacement: KairoChipTitlePlacement
    private let isSelected: Bool
    private let action: () -> Void

    public init(
        _ title: String,
        samples: [Double],
        ratio: KairoChipRatio = .square,
        titlePlacement: KairoChipTitlePlacement = .outside,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.samples = samples
        self.ratio = ratio
        self.titlePlacement = titlePlacement
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        KairoChipCore(
            title: title,
            titlePlacement: titlePlacement,
            ratio: ratio,
            isSelected: isSelected,
            fillsEdgeToEdge: false,
            action: action
        ) { _, _ in
            Canvas { context, size in
                let pad = LayoutTokens.Chip.curveInset
                let w = max(1, size.width - (pad * 2))
                let h = max(1, size.height - (pad * 2))
                let maxVal = max(1.18, (samples.max() ?? 1.0) + 0.08)

                func point(index: Int, value: Double) -> CGPoint {
                    let t = samples.count > 1 ? CGFloat(index) / CGFloat(samples.count - 1) : 1.0
                    let x = pad + (t * w)
                    let normY = CGFloat(min(max(value, 0.0), maxVal) / maxVal)
                    let y = pad + ((1.0 - normY) * h)
                    return CGPoint(x: x, y: y)
                }

                let targetY = point(index: 0, value: 1.0).y
                var baseline = Path()
                baseline.move(to: CGPoint(x: pad, y: targetY))
                baseline.addLine(to: CGPoint(x: size.width - pad, y: targetY))
                context.stroke(
                    baseline,
                    with: .color(ColorTokens.borderPrimary),
                    style: StrokeStyle(lineWidth: BorderTokens.hairlineBorder, dash: [2, 2])
                )

                var curve = Path()
                for (idx, val) in samples.enumerated() {
                    let pt = point(index: idx, value: val)
                    if idx == 0 {
                        curve.move(to: pt)
                    } else {
                        curve.addLine(to: pt)
                    }
                }
                context.stroke(
                    curve,
                    with: .color(ColorTokens.accentPrimary),
                    style: StrokeStyle(
                        lineWidth: LayoutTokens.Chip.curveLineWidth,
                        lineCap: .round,
                        lineJoin: .round
                    )
                )
            }
        }
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoCurveChip") {
    @Previewable @State var selected = "Smooth"

    LazyVGrid(
        columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 4),
        spacing: SpacingTokens.xs
    ) {
        KairoCurveChip("Raw", samples: [0.0, 0.0, 1.0, 1.0], isSelected: selected == "Raw") { selected = "Raw" }
        KairoCurveChip("Smooth", samples: [0.0, 0.25, 0.62, 0.88, 0.98, 1.0], isSelected: selected == "Smooth") { selected = "Smooth" }
        KairoCurveChip("Medium", samples: [0.0, 0.42, 0.85, 1.02, 1.0], isSelected: selected == "Medium") { selected = "Medium" }
        KairoCurveChip("Rapid", samples: [0.0, 0.72, 1.12, 0.98, 1.0], isSelected: selected == "Rapid") { selected = "Rapid" }
    }
    .padding(SpacingTokens.md)
    .frame(width: LayoutTokens.Editor.sidebarContentWidth)
    .background(ColorTokens.primary)
}
#endif
