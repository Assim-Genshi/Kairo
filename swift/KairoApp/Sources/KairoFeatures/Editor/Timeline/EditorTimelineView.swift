import SwiftUI
import KairoDesignSystem

private struct TimelineHorizontalOffsetPreferenceKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Bottom row of the 3-row Editor workspace: transparent multi-track timeline with a pinned
/// non-scrolling floating pill ruler on top, compact icon-only left headers, vertically &
/// horizontally scrollable track lanes, and a synced full-height playhead.
public struct EditorTimelineView: View {
    private let model: EditorModel

    @State private var horizontalScrollOffset: CGFloat = 0

    public init(model: EditorModel) {
        self.model = model
    }

    public var body: some View {
        let maskTrackHeight = TimelineMaskTrackView.totalHeight(for: model.project.timeline.masks)
        let showsExposures = !model.exposures.isEmpty
        let showsVoiceOver = !model.project.timeline.voiceovers.isEmpty || model.isRecordingVoiceOver
        let showsLayout = model.recording.hasCamera

        let rulerTopInset = SpacingTokens.xxs
        let exposureHeight = LayoutTokens.Editor.timelineExposureStripHeight

        let tracksContentHeight =
            TimelineTrackStyle.clips.rowHeight
            + TimelineTrackStyle.zoom.rowHeight
            + maskTrackHeight
            + (showsExposures ? exposureHeight : 0)
            + (showsVoiceOver ? TimelineTrackStyle.voiceOver.rowHeight : 0)
            + (showsLayout ? TimelineTrackStyle.layout.rowHeight : 0)

        let outerPadding = LayoutTokens.FloatingPanel.outerPadding
        let headerGap = SpacingTokens.xs

        GeometryReader { proxy in
            let viewportWidth = max(
                240,
                proxy.size.width
                    - LayoutTokens.Editor.timelineHeaderWidth
                    - headerGap
                    - (outerPadding * 2)
            )
            let contentWidth = max(viewportWidth, viewportWidth * CGFloat(model.timelineZoom))
            let maxScrollOffset = max(0, contentWidth - viewportWidth)
            let effectiveScrollOffset = min(max(0, horizontalScrollOffset), maxScrollOffset)
            let space = TimelineCoordinateSpace(
                durationMs: model.durationMs,
                contentWidth: contentWidth,
                links: model.timeMapLinks
            )
            let visibleTimelineHeight = max(0, proxy.size.height - outerPadding - rulerTopInset)

            ZStack(alignment: .topLeading) {
                VStack(spacing: 0) {
                    // Fixed top ruler row (never scrolls vertically; pill stays fixed width on zoom)
                    HStack(alignment: .center, spacing: headerGap) {
                        Color.clear
                            .frame(
                                width: LayoutTokens.Editor.timelineHeaderWidth,
                                height: LayoutTokens.Editor.timelineRulerHeight
                            )

                        TimelineRulerView(
                            space: space,
                            viewportWidth: viewportWidth,
                            scrollOffsetX: effectiveScrollOffset
                        ) { targetMs in
                            model.seek(toPlaybackMs: targetMs)
                        }
                    }
                    .padding(.top, rulerTopInset)
                    .padding(.bottom, LayoutTokens.Editor.timelineRulerBottomGap)

                    // Vertically & horizontally scrollable tracks beneath the fixed ruler
                    ScrollView(.vertical) {
                        HStack(alignment: .top, spacing: headerGap) {
                            // Fixed left icon-only track headers (scroll vertically with tracks)
                            VStack(spacing: 0) {
                                TimelineTrackHeaderView(
                                    style: .clips,
                                    count: max(1, model.project.timeline.slices.count)
                                )
                                TimelineTrackHeaderView(
                                    style: .zoom,
                                    count: model.project.timeline.zooms.count
                                )
                                TimelineTrackHeaderView(
                                    style: .mask,
                                    height: maskTrackHeight,
                                    count: model.project.timeline.masks.count
                                )

                                if showsExposures {
                                    ZStack {
                                        KairoIconView(
                                            .triangleAlert,
                                            size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs
                                        )
                                        .foregroundStyle(ColorTokens.trackWarning)
                                    }
                                    .frame(
                                        width: LayoutTokens.Editor.timelineHeaderWidth,
                                        height: exposureHeight
                                    )
                                    .contentShape(.rect)
                                    .kairoTooltip(
                                        "Exposed · \(model.exposures.count)",
                                        edge: .trailing
                                    )
                                    .accessibilityElement(children: .ignore)
                                    .accessibilityLabel("Exposed, \(model.exposures.count)")
                                }

                                if showsVoiceOver {
                                    TimelineTrackHeaderView(
                                        style: .voiceOver,
                                        count: model.project.timeline.voiceovers.count
                                    )
                                }

                                if showsLayout {
                                    TimelineTrackHeaderView(
                                        style: .layout,
                                        count: model.project.timeline.layouts.count
                                    )
                                }
                            }

                            // Horizontally scrollable track lanes synced to the fixed ruler pill
                            ScrollView(.horizontal) {
                                VStack(spacing: 0) {
                                    TimelineClipsTrackView(model: model, space: space)
                                    TimelineZoomTrackView(model: model, space: space)
                                    TimelineMaskTrackView(model: model, space: space)

                                    if showsExposures {
                                        TimelineExposureStripView(model: model, space: space)
                                    }

                                    if showsVoiceOver {
                                        TimelineVoiceOverTrackView(model: model, space: space)
                                    }

                                    if showsLayout {
                                        TimelineLayoutTrackView(model: model, space: space)
                                    }
                                }
                                .coordinateSpace(name: "timelineContent")
                                .frame(
                                    width: contentWidth,
                                    height: tracksContentHeight,
                                    alignment: .topLeading
                                )
                                .background {
                                    GeometryReader { contentGeo in
                                        Color.clear.preference(
                                            key: TimelineHorizontalOffsetPreferenceKey.self,
                                            value: max(0, -contentGeo.frame(in: .named("timelineHScroll")).minX)
                                        )
                                    }
                                }
                            }
                            .coordinateSpace(name: "timelineHScroll")
                            .onPreferenceChange(TimelineHorizontalOffsetPreferenceKey.self) { offset in
                                if abs(horizontalScrollOffset - offset) >= 0.25 {
                                    horizontalScrollOffset = offset
                                }
                            }
                        }
                        .padding(.bottom, rulerTopInset)
                    }
                }
                .padding(.horizontal, outerPadding)
                .padding(.bottom, outerPadding)

                // Full-height playhead synced to the fixed ruler pill and scrolled tracks
                ZStack(alignment: .topLeading) {
                    TimelinePlayheadView(
                        space: space,
                        playheadMs: model.playheadMs,
                        totalHeight: visibleTimelineHeight,
                        viewportWidth: viewportWidth,
                        scrollOffsetX: effectiveScrollOffset
                    ) { targetMs in
                        model.seek(toPlaybackMs: targetMs)
                    }
                }
                .frame(width: viewportWidth, height: visibleTimelineHeight, alignment: .topLeading)
                .coordinateSpace(name: "timelineViewport")
                .offset(
                    x: outerPadding + LayoutTokens.Editor.timelineHeaderWidth + headerGap,
                    y: rulerTopInset
                )
            }
        }
        .frame(minHeight: LayoutTokens.Editor.timelineMinHeight)
    }
}
