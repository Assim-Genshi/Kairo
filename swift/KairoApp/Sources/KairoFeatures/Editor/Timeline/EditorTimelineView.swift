import SwiftUI
import KairoDesignSystem

/// Bottom row of the 3-row Editor workspace: transparent multi-track timeline with compact
/// icon-only left headers (hover tooltips for track info), a floating pill time ruler divider,
/// synchronized horizontally scrollable lanes, and a full-height playhead.
public struct EditorTimelineView: View {
    private let model: EditorModel

    public init(model: EditorModel) {
        self.model = model
    }

    public var body: some View {
        let maskTrackHeight = TimelineMaskTrackView.totalHeight(for: model.project.timeline.masks)
        let showsExposures = !model.exposures.isEmpty
        let showsVoiceOver = !model.project.timeline.voiceovers.isEmpty || model.isRecordingVoiceOver
        let showsLayout = model.recording.hasCamera

        let rulerTopInset = SpacingTokens.xxs
        let rulerBandHeight =
            LayoutTokens.Editor.timelineRulerHeight
            + LayoutTokens.Editor.timelineRulerBottomGap
        let exposureHeight = LayoutTokens.Editor.timelineExposureStripHeight

        let totalTracksHeight =
            rulerBandHeight
            + TimelineTrackStyle.clips.rowHeight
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
            let space = TimelineCoordinateSpace(
                durationMs: model.durationMs,
                contentWidth: contentWidth,
                links: model.timeMapLinks
            )

            ScrollView(.vertical) {
                HStack(alignment: .top, spacing: headerGap) {
                    // Fixed transparent left icon-only track headers
                    VStack(spacing: 0) {
                        Color.clear
                            .frame(
                                width: LayoutTokens.Editor.timelineHeaderWidth,
                                height: rulerBandHeight
                            )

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
                    .padding(.top, rulerTopInset)

                    // Synchronized horizontally scrollable floating ruler + track lanes + playhead
                    ScrollView(.horizontal) {
                        ZStack(alignment: .topLeading) {
                            VStack(spacing: 0) {
                                TimelineRulerView(space: space) { targetMs in
                                    model.seek(toPlaybackMs: targetMs)
                                }
                                .padding(.bottom, LayoutTokens.Editor.timelineRulerBottomGap)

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

                            TimelinePlayheadView(
                                space: space,
                                playheadMs: model.playheadMs,
                                totalHeight: totalTracksHeight
                            ) { targetMs in
                                model.seek(toPlaybackMs: targetMs)
                            }
                        }
                        .coordinateSpace(name: "timelineContent")
                        .frame(width: contentWidth, height: totalTracksHeight, alignment: .topLeading)
                        .padding(.vertical, rulerTopInset)
                    }
                }
                .padding(.horizontal, outerPadding)
                .padding(.bottom, outerPadding)
            }
        }
        .frame(minHeight: LayoutTokens.Editor.timelineMinHeight)
    }
}
