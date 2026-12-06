import SwiftUI
import KairoDesignSystem

/// Transparent pinned time ruler with vertically centered timecode steps and dot subdivisions
/// spanning the full timeline duration (including +20% trailing headroom, softly dimmed past
/// the video's playback end).
public struct TimelineRulerView: View {
    public struct LabelMark: Equatable, Sendable {
        public let ms: Double
        public let x: CGFloat
        public let isBeyondPlayback: Bool
    }

    public struct DotMark: Equatable, Sendable {
        public let x: CGFloat
        public let isBeyondPlayback: Bool
    }

    public struct RulerLayout: Equatable, Sendable {
        public let stepMs: Double
        public let labels: [LabelMark]
        public let dots: [DotMark]

        public var dotPositionsX: [CGFloat] {
            dots.map(\.x)
        }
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

    /// Computes non-overlapping centered timecode labels and minor subdivision dots across
    /// `0...space.timelineDurationMs` in content space.
    public static func layoutMarks(for space: TimelineCoordinateSpace) -> RulerLayout {
        let step = tickStepMs(for: space)
        let labelInset = LayoutTokens.Editor.timelineRulerLabelInset
        let minLabelGap: CGFloat = labelInset * 2
        let dotEdgeInset: CGFloat = SpacingTokens.md
        let minorSubdivisions = 4
        let totalMs = space.timelineDurationMs

        var labels: [LabelMark] = []
        var t = 0.0
        while t <= totalMs + 0.1 {
            let rawX = space.x(forPlaybackMs: t)
            let clampedX = max(labelInset, min(space.contentWidth - labelInset, rawX))
            if let last = labels.last, clampedX - last.x < minLabelGap {
                t += step
                continue
            }
            labels.append(
                LabelMark(
                    ms: t,
                    x: clampedX,
                    isBeyondPlayback: t > space.durationMs + 1.0
                )
            )
            t += step
        }

        var dots: [DotMark] = []
        let minorStep = step / Double(minorSubdivisions)
        var majorStart = 0.0
        while majorStart <= totalMs {
            for subdivision in 1..<minorSubdivisions {
                let dotMs = majorStart + minorStep * Double(subdivision)
                guard dotMs < totalMs else { break }
                let x = space.x(forPlaybackMs: dotMs)
                guard x >= dotEdgeInset, x <= space.contentWidth - dotEdgeInset else { continue }
                let collidesWithLabel = labels.contains { abs($0.x - x) < labelInset }
                if !collidesWithLabel {
                    dots.append(DotMark(x: x, isBeyondPlayback: dotMs > space.durationMs + 1.0))
                }
            }
            majorStart += step
        }

        return RulerLayout(stepMs: step, labels: labels, dots: dots)
    }

    public var body: some View {
        let height = LayoutTokens.Editor.timelineRulerHeight
        let visibleWidth = max(1, viewportWidth ?? space.contentWidth)
        let clampedScrollX = min(max(0, scrollOffsetX), max(0, space.contentWidth - visibleWidth))
        let layout = Self.layoutMarks(for: space)
        let showTenths = layout.stepMs < 1_000
        let dotSize = LayoutTokens.Editor.timelineRulerDotSize
        let labelInset = LayoutTokens.Editor.timelineRulerLabelInset

        let visibleLabels = layout.labels.filter { mark in
            let viewX = mark.x - clampedScrollX
            return viewX >= -labelInset && viewX <= visibleWidth + labelInset
        }

        ZStack(alignment: .topLeading) {
            // Centered minor subdivision dots scrolled inside the transparent ruler band
            Canvas { context, size in
                let centerY = size.height * 0.5
                let radius = dotSize * 0.5
                let activeDotColor = ColorTokens.contentDimmed.opacity(0.65)
                let tailDotColor = ColorTokens.contentDimmed.opacity(0.28)

                for dot in layout.dots {
                    let viewX = dot.x - clampedScrollX
                    guard viewX >= -dotSize, viewX <= size.width + dotSize else { continue }
                    let rect = CGRect(
                        x: viewX - radius,
                        y: centerY - radius,
                        width: dotSize,
                        height: dotSize
                    )
                    context.fill(
                        Path(ellipseIn: rect),
                        with: .color(dot.isBeyondPlayback ? tailDotColor : activeDotColor)
                    )
                }
            }

            // Centered timecode step labels scrolled inside the transparent ruler band
            ForEach(visibleLabels, id: \.ms) { mark in
                Text(EditorTimecodeFormatter.rulerPaddedTick(ms: mark.ms, includeTenths: showTenths))
                    .font(TypographyTokens.monoSmall)
                    .foregroundStyle(
                        mark.isBeyondPlayback ? ColorTokens.contentDimmed : ColorTokens.contentSecondary
                    )
                    .opacity(mark.isBeyondPlayback ? OpacityTokens.placeholder : 1.0)
                    .position(x: mark.x - clampedScrollX, y: height * 0.5)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: visibleWidth, height: height)
        .clipped()
        .contentShape(.rect)
        .kairoCursor(.pointingHand)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { gesture in
                    onSeek(space.playbackMs(forX: gesture.location.x + clampedScrollX))
                }
        )
    }
}
