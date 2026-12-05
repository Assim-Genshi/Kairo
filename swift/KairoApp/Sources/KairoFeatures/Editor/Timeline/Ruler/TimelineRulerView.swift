import SwiftUI
import KairoDesignSystem

/// Fixed-width floating pill time ruler with vertically centered timecode steps and dot subdivisions.
/// The pill container stays pinned to `viewportWidth` while its inner markings scroll in sync with
/// `scrollOffsetX`, preventing the pill edges from clipping when zooming into the timeline.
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
    private let viewportWidth: CGFloat?
    private let scrollOffsetX: CGFloat
    private let onSeek: (Double) -> Void

    public init(
        space: TimelineCoordinateSpace,
        viewportWidth: CGFloat? = nil,
        scrollOffsetX: CGFloat = 0,
        onSeek: @escaping (Double) -> Void
    ) {
        self.space = space
        self.viewportWidth = viewportWidth
        self.scrollOffsetX = scrollOffsetX
        self.onSeek = onSeek
    }

    public static func tickStepMs(for space: TimelineCoordinateSpace) -> Double {
        let targetSpacingPx: CGFloat = 104
        let rawMs = Double(targetSpacingPx / max(space.pixelsPerMs, 0.0001))
        let candidates: [Double] = [500, 1_000, 2_000, 5_000, 10_000, 15_000, 30_000, 60_000, 120_000]
        return candidates.first(where: { $0 >= rawMs }) ?? 120_000
    }

    /// Computes non-overlapping centered timecode labels and minor subdivision dots in content space.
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
        let pillWidth = max(1, viewportWidth ?? space.contentWidth)
        let clampedScrollX = min(max(0, scrollOffsetX), max(0, space.contentWidth - pillWidth))
        let layout = Self.layoutMarks(for: space)
        let showTenths = layout.stepMs < 1_000
        let dotSize = LayoutTokens.Editor.timelineRulerDotSize
        let labelInset = LayoutTokens.Editor.timelineRulerLabelInset
        let dotEdgeInset: CGFloat = SpacingTokens.md

        let visibleLabels = layout.labels.filter { mark in
            let viewX = mark.x - clampedScrollX
            return viewX >= -labelInset && viewX <= pillWidth + labelInset
        }

        ZStack(alignment: .topLeading) {
            // Centered minor subdivision dots scrolled inside the fixed pill
            Canvas { context, size in
                let centerY = size.height * 0.5
                let radius = dotSize * 0.5
                let dotColor = ColorTokens.contentDimmed.opacity(0.65)

                for contentX in layout.dotPositionsX {
                    let viewX = contentX - clampedScrollX
                    guard viewX >= dotEdgeInset, viewX <= size.width - dotEdgeInset else { continue }
                    let rect = CGRect(
                        x: viewX - radius,
                        y: centerY - radius,
                        width: dotSize,
                        height: dotSize
                    )
                    context.fill(Path(ellipseIn: rect), with: .color(dotColor))
                }
            }

            // Centered timecode step labels scrolled inside the fixed pill
            ForEach(visibleLabels, id: \.ms) { mark in
                Text(EditorTimecodeFormatter.rulerPaddedTick(ms: mark.ms, includeTenths: showTenths))
                    .font(TypographyTokens.monoSmall)
                    .foregroundStyle(ColorTokens.contentSecondary)
                    .position(x: mark.x - clampedScrollX, y: height * 0.5)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: pillWidth, height: height)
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
                    onSeek(space.playbackMs(forX: gesture.location.x + clampedScrollX))
                }
        )
    }
}
