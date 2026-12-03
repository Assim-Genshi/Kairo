import SwiftUI
import KairoDesignSystem

/// Adaptive millisecond time ruler supporting click and continuous scrub seeking.
public struct TimelineRulerView: View {
    private let space: TimelineCoordinateSpace
    private let onSeek: (Double) -> Void

    public init(space: TimelineCoordinateSpace, onSeek: @escaping (Double) -> Void) {
        self.space = space
        self.onSeek = onSeek
    }

    private var tickStepMs: Double {
        let targetSpacingPx: CGFloat = 88
        let rawMs = Double(targetSpacingPx / max(space.pixelsPerMs, 0.0001))
        let candidates: [Double] = [500, 1_000, 2_000, 5_000, 10_000, 15_000, 30_000, 60_000, 120_000]
        return candidates.first(where: { $0 >= rawMs }) ?? 120_000
    }

    private var majorTicks: [Double] {
        let step = tickStepMs
        var ticks: [Double] = []
        var t = 0.0
        while t <= space.durationMs + 0.1 {
            ticks.append(t)
            t += step
        }
        return ticks
    }

    public var body: some View {
        let step = tickStepMs
        let showTenths = step < 1000
        let minorSubdivisions = 4

        ZStack(alignment: .topLeading) {
            ColorTokens.editorCardSurface

            Canvas { context, size in
                let minorStep = step / Double(minorSubdivisions)
                var t = 0.0
                while t <= space.durationMs {
                    let x = space.x(forPlaybackMs: t)
                    let isMajor = abs(t.remainder(dividingBy: step)) < 1.0
                    let tickHeight: CGFloat = isMajor ? 10 : 5
                    var path = Path()
                    path.move(to: CGPoint(x: x, y: size.height - tickHeight))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                    context.stroke(
                        path,
                        with: .color(isMajor ? ColorTokens.contentSecondary : ColorTokens.borderPrimary),
                        lineWidth: isMajor ? 1 : BorderTokens.hairlineBorder
                    )
                    t += minorStep
                }
            }

            ForEach(majorTicks, id: \.self) { tick in
                Text(EditorTimecodeFormatter.rulerTick(ms: tick, includeTenths: showTenths))
                    .font(TypographyTokens.monoSmall)
                    .foregroundStyle(ColorTokens.contentDimmed)
                    .position(
                        x: max(18, min(space.contentWidth - 18, space.x(forPlaybackMs: tick))),
                        y: LayoutTokens.Editor.timelineRulerHeight * 0.36
                    )
                    .allowsHitTesting(false)
            }
        }
        .frame(width: space.contentWidth, height: LayoutTokens.Editor.timelineRulerHeight)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ColorTokens.borderPrimary)
                .frame(height: BorderTokens.hairlineBorder)
        }
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { gesture in
                    onSeek(space.playbackMs(forX: gesture.location.x))
                }
        )
    }
}
