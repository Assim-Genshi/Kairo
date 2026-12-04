import SwiftUI
import KairoDesignSystem

/// Floating pill time ruler with vertically centered timecode steps and dot subdivisions,
/// supporting click and continuous scrub seeking.
public struct TimelineRulerView: View {
    public struct LabelMark: Equatable, Sendable {
        public let ms: Double
        public let x: CGFloat
    }

    public struct RulerLayout: Equatable, Sendable {
        public let stepMs: Double
        public let labels: [LabelMark]
        public let dotPositionsX: [CGFloat]
    }

    private let space: TimelineCoordinateSpace
    private let onSeek: (Double) -> Void

    public init(space: TimelineCoordinateSpace, onSeek: @escaping (Double) -> Void) {
        self.space = space
        self.onSeek = onSeek
    }

    public static func tickStepMs(for space: TimelineCoordinateSpace) -> Double {
        let targetSpacingPx: CGFloat = 104
        let rawMs = Double(targetSpacingPx / max(space.pixelsPerMs, 0.0001))
        let candidates: [Double] = [500, 1_000, 2_000, 5_000, 10_000, 15_000, 30_000, 60_000, 120_000]
        return candidates.first(where: { $0 >= rawMs }) ?? 120_000
    }

    /// Computes non-overlapping centered timecode labels and minor subdivision dots.
    public static func layoutMarks(for space: TimelineCoordinateSpace) -> RulerLayout {
        let step = tickStepMs(for: space)
        let labelInset = LayoutTokens.Editor.timelineRulerLabelInset
        let minLabelGap: CGFloat = labelInset * 2
        let dotEdgeInset: CGFloat = SpacingTokens.md
        let minorSubdivisions = 4

        var labels: [LabelMark] = []
        var t = 0.0
        while t <= space.durationMs + 0.1 {
            let rawX = space.x(forPlaybackMs: t)
            let clampedX = max(labelInset, min(space.contentWidth - labelInset, rawX))
            if let last = labels.last, clampedX - last.x < minLabelGap {
                t += step
                continue
            }
            labels.append(LabelMark(ms: t, x: clampedX))
            t += step
        }

        var dotPositionsX: [CGFloat] = []
        let minorStep = step / Double(minorSubdivisions)
        var majorStart = 0.0
        while majorStart <= space.durationMs {
            for subdivision in 1..<minorSubdivisions {
                let dotMs = majorStart + minorStep * Double(subdivision)
                guard dotMs < space.durationMs else { break }
                let x = space.x(forPlaybackMs: dotMs)
                guard x >= dotEdgeInset, x <= space.contentWidth - dotEdgeInset else { continue }
                let collidesWithLabel = labels.contains { abs($0.x - x) < labelInset }
                if !collidesWithLabel {
                    dotPositionsX.append(x)
                }
            }
            majorStart += step
        }

        return RulerLayout(stepMs: step, labels: labels, dotPositionsX: dotPositionsX)
    }

    public var body: some View {
        let height = LayoutTokens.Editor.timelineRulerHeight
        let layout = Self.layoutMarks(for: space)
        let showTenths = layout.stepMs < 1_000
        let dotSize = LayoutTokens.Editor.timelineRulerDotSize

        ZStack(alignment: .topLeading) {
            // Centered minor subdivision dots (no tall major tick lines)
            Canvas { context, size in
                let centerY = size.height * 0.5
                let radius = dotSize * 0.5
                let dotColor = ColorTokens.contentDimmed.opacity(0.65)

                for x in layout.dotPositionsX {
                    let rect = CGRect(
                        x: x - radius,
                        y: centerY - radius,
                        width: dotSize,
                        height: dotSize
                    )
                    context.fill(Path(ellipseIn: rect), with: .color(dotColor))
                }
            }

            // Centered timecode step labels
            ForEach(layout.labels, id: \.ms) { mark in
                Text(EditorTimecodeFormatter.rulerPaddedTick(ms: mark.ms, includeTenths: showTenths))
                    .font(TypographyTokens.monoSmall)
                    .foregroundStyle(ColorTokens.contentSecondary)
                    .position(x: mark.x, y: height * 0.5)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: space.contentWidth, height: height)
        .background(ColorTokens.secondary)
        .clipShape(.rect(cornerRadius: RadiusTokens.pill, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: RadiusTokens.pill, style: .continuous)
                .strokeBorder(ColorTokens.borderPrimary, lineWidth: BorderTokens.hairlineBorder)
        }
        .background {
            RoundedRectangle(cornerRadius: RadiusTokens.pill, style: .continuous)
                .fill(ColorTokens.secondary)
                .shadow(
                    color: ColorTokens.shadowControl,
                    radius: ShadowTokens.controlBlur,
                    y: ShadowTokens.controlOffsetY
                )
                .allowsHitTesting(false)
        }
        .contentShape(.rect(cornerRadius: RadiusTokens.pill, style: .continuous))
        .kairoCursor(.pointingHand)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { gesture in
                    onSeek(space.playbackMs(forX: gesture.location.x))
                }
        )
    }
}
