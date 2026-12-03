import SwiftUI
import KairoDesignSystem

/// Bottom row of the 3-row Editor workspace: fixed left track headers paired with a
/// synchronized horizontally scrollable ruler, multi-track lanes, exposure strip, and playhead.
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

        let totalTracksHeight =
            LayoutTokens.Editor.timelineRulerHeight
            + TimelineTrackStyle.clips.rowHeight
            + TimelineTrackStyle.zoom.rowHeight
            + maskTrackHeight
            + (showsExposures ? 24 : 0)
            + (showsVoiceOver ? TimelineTrackStyle.voiceOver.rowHeight : 0)
            + (showsLayout ? TimelineTrackStyle.layout.rowHeight : 0)

        GeometryReader { proxy in
            let viewportWidth = max(240, proxy.size.width - LayoutTokens.Editor.timelineHeaderWidth)
            let contentWidth = max(viewportWidth, viewportWidth * CGFloat(model.timelineZoom))
            let space = TimelineCoordinateSpace(
                durationMs: model.durationMs,
                contentWidth: contentWidth,
                links: model.timeMapLinks
            )

            ScrollView(.vertical) {
                HStack(alignment: .top, spacing: 0) {
                    // Fixed left track headers
                    VStack(spacing: 0) {
                        HStack {
                            Text("TIMELINE")
                                .font(TypographyTokens.monoSmall)
                                .foregroundStyle(ColorTokens.contentDimmed)
                            Spacer()
                        }
                        .padding(.horizontal, SpacingTokens.sm)
                        .frame(
                            width: LayoutTokens.Editor.timelineHeaderWidth,
                            height: LayoutTokens.Editor.timelineRulerHeight
                        )
                        .background(ColorTokens.editorCardSurface)
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(ColorTokens.borderPrimary)
                                .frame(height: BorderTokens.hairlineBorder)
                        }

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
                            HStack(spacing: SpacingTokens.xs) {
                                KairoIconView(.triangleAlert, size: 12)
                                    .foregroundStyle(ColorTokens.trackWarning)
                                Text("Exposed")
                                    .font(TypographyTokens.monoSmall)
                                    .foregroundStyle(ColorTokens.trackWarning)
                                Spacer()
                            }
                            .padding(.horizontal, SpacingTokens.sm)
                            .frame(width: LayoutTokens.Editor.timelineHeaderWidth, height: 24)
                            .background(ColorTokens.trackWarning.opacity(0.08))
                            .overlay(alignment: .bottom) {
                                Rectangle()
                                    .fill(ColorTokens.borderPrimary)
                                    .frame(height: BorderTokens.hairlineBorder)
                            }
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
                    .overlay(alignment: .trailing) {
                        Rectangle()
                            .fill(ColorTokens.borderPrimary)
                            .frame(width: BorderTokens.hairlineBorder)
                    }

                    // Synchronized horizontally scrollable track lanes + ruler + playhead
                    ScrollView(.horizontal) {
                        ZStack(alignment: .topLeading) {
                            VStack(spacing: 0) {
                                TimelineRulerView(space: space) { targetMs in
                                    model.seek(toPlaybackMs: targetMs)
                                }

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
                    }
                }
            }
        }
        .frame(minHeight: LayoutTokens.Editor.timelineMinHeight)
        .background(ColorTokens.primary)
    }
}
