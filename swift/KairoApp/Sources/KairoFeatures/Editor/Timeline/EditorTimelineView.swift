import SwiftUI
import KairoDesignSystem

private struct TimelineScrollOffsetPreferenceKey: PreferenceKey {
    static let defaultValue: CGPoint = .zero

    static func reduce(value: inout CGPoint, nextValue: () -> CGPoint) {
        value = nextValue()
    }
}

/// Bottom row of the Editor workspace: a single floating island (matching `EditorSidebarView`)
/// combining the left editing tools rail, a transparent pinned time ruler with +20% trailing
/// headroom, vertically & horizontally scrollable track lanes with soft scroll-edge fades,
/// magnetic snap guides, frozen trim scaling, and a synced playhead.
public struct EditorTimelineView: View {
    private let model: EditorModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var horizontalScrollOffset: CGFloat = 0
    @State private var verticalScrollOffset: CGFloat = 0
    @State private var frozenTimelineDurationMs: Double?
    @State private var activeSnapGuideX: CGFloat?

    public init(model: EditorModel) {
        self.model = model
    }

    public var body: some View {
        let maskTrackHeight = TimelineMaskTrackView.totalHeight(for: model.project.timeline.masks)
        let showsVoiceOver = !model.project.timeline.voiceovers.isEmpty || model.isRecordingVoiceOver
        let showsLayout = model.recording.hasCamera

        let tracksContentHeight =
            TimelineTrackStyle.clips.rowHeight
            + TimelineTrackStyle.zoom.rowHeight
            + maskTrackHeight
            + (showsVoiceOver ? TimelineTrackStyle.voiceOver.rowHeight : 0)
            + (showsLayout ? TimelineTrackStyle.layout.rowHeight : 0)

        let outerPadding = LayoutTokens.FloatingPanel.outerPadding
        let islandPadding = LayoutTokens.Editor.timelineIslandPadding
        let verticalInset = SpacingTokens.xs
        let fadeWidth = LayoutTokens.Editor.timelineEdgeFadeWidth
        let liveTimelineDurationMs = TimelineCoordinateSpace.defaultTimelineDurationMs(
            forPlaybackMs: model.durationMs
        )
        let effectiveTimelineDurationMs = frozenTimelineDurationMs ?? liveTimelineDurationMs

        GeometryReader { proxy in
            let islandWidth = max(320, proxy.size.width - (outerPadding * 2))
            let islandHeight = max(0, proxy.size.height - outerPadding)
            let viewportWidth = max(
                240,
                islandWidth
                    - LayoutTokens.Editor.timelineToolsWidth
                    - BorderTokens.hairlineBorder
                    - (islandPadding * 2)
            )
            let contentWidth = max(viewportWidth, viewportWidth * CGFloat(model.timelineZoom))
            let maxScrollOffset = max(0, contentWidth - viewportWidth)
            let effectiveScrollOffset = min(max(0, horizontalScrollOffset), maxScrollOffset)

            let tracksViewportHeight = max(
                1,
                islandHeight
                    - verticalInset
                    - LayoutTokens.Editor.timelineRulerHeight
                    - LayoutTokens.Editor.timelineRulerBottomGap
                    - verticalInset
            )
            let maxVerticalScrollOffset = max(0, tracksContentHeight - tracksViewportHeight)
            let effectiveVerticalScrollOffset = min(max(0, verticalScrollOffset), maxVerticalScrollOffset)

            let leadingFadeIntensity = fadeWidth > 0 ? min(1, effectiveScrollOffset / fadeWidth) : 0
            let trailingFadeIntensity = fadeWidth > 0
                ? min(1, max(0, maxScrollOffset - effectiveScrollOffset) / fadeWidth)
                : 0
            let topFadeIntensity = fadeWidth > 0 ? min(1, effectiveVerticalScrollOffset / fadeWidth) : 0
            let bottomFadeIntensity = fadeWidth > 0
                ? min(1, max(0, maxVerticalScrollOffset - effectiveVerticalScrollOffset) / fadeWidth)
                : 0

            let space = TimelineCoordinateSpace(
                durationMs: model.durationMs,
                timelineDurationMs: effectiveTimelineDurationMs,
                contentWidth: contentWidth,
                links: model.timeMapLinks
            )
            let visiblePlayheadHeight = max(0, islandHeight - (verticalInset * 2))

            HStack(spacing: 0) {
                TimelineToolsView(model: model)

                Rectangle()
                    .fill(ColorTokens.borderPrimary)
                    .frame(width: BorderTokens.hairlineBorder)

                ZStack(alignment: .topLeading) {
                    VStack(spacing: 0) {
                        // Pinned transparent ruler synced to horizontal track scrolling
                        TimelineRulerView(
                            space: space,
                            viewportWidth: viewportWidth,
                            scrollOffsetX: effectiveScrollOffset
                        ) { targetMs in
                            model.seek(toPlaybackMs: targetMs)
                        }
                        .overlay(alignment: .leading) {
                            KairoScrollEdgeFadeView(
                                edge: .leading,
                                intensity: leadingFadeIntensity
                            )
                        }
                        .overlay(alignment: .trailing) {
                            KairoScrollEdgeFadeView(
                                edge: .trailing,
                                intensity: trailingFadeIntensity
                            )
                        }
                        .padding(.horizontal, islandPadding)
                        .padding(.top, verticalInset)
                        .padding(.bottom, LayoutTokens.Editor.timelineRulerBottomGap)

                        // Vertically & horizontally scrollable tracks with soft edge fades
                        ScrollView(.vertical) {
                            ScrollView(.horizontal) {
                                ZStack(alignment: .topLeading) {
                                    VStack(spacing: 0) {
                                        TimelineClipsTrackView(
                                            model: model,
                                            space: space,
                                            onTrimActiveChanged: { isTrimming in
                                                handleClipTrimActiveChanged(
                                                    isTrimming: isTrimming,
                                                    currentDurationMs: liveTimelineDurationMs
                                                )
                                            },
                                            onSnapGuideChanged: { activeSnapGuideX = $0 }
                                        )
                                        TimelineZoomTrackView(
                                            model: model,
                                            space: space,
                                            onSnapGuideChanged: { activeSnapGuideX = $0 }
                                        )
                                        TimelineMaskTrackView(
                                            model: model,
                                            space: space,
                                            onSnapGuideChanged: { activeSnapGuideX = $0 }
                                        )

                                        if showsVoiceOver {
                                            TimelineVoiceOverTrackView(
                                                model: model,
                                                space: space,
                                                onSnapGuideChanged: { activeSnapGuideX = $0 }
                                            )
                                        }

                                        if showsLayout {
                                            TimelineLayoutTrackView(
                                                model: model,
                                                space: space,
                                                onSnapGuideChanged: { activeSnapGuideX = $0 }
                                            )
                                        }
                                    }

                                    // Subtle vertical hairline marking the end of the active video before +20% headroom
                                    Rectangle()
                                        .fill(ColorTokens.borderPrimary)
                                        .frame(width: BorderTokens.hairlineBorder, height: tracksContentHeight)
                                        .offset(x: space.playbackWidth)
                                        .allowsHitTesting(false)

                                    // Active magnetic snap guide while moving or trimming
                                    if let activeSnapGuideX {
                                        Rectangle()
                                            .fill(ColorTokens.accentPrimary.opacity(0.65))
                                            .frame(width: 1, height: tracksContentHeight)
                                            .offset(x: activeSnapGuideX)
                                            .allowsHitTesting(false)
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
                                        let hOffset = max(0, -contentGeo.frame(in: .named("timelineHScroll")).minX)
                                        let vOffset = max(0, -contentGeo.frame(in: .named("timelineVScroll")).minY)
                                        Color.clear.preference(
                                            key: TimelineScrollOffsetPreferenceKey.self,
                                            value: CGPoint(x: hOffset, y: vOffset)
                                        )
                                    }
                                }
                            }
                            .coordinateSpace(name: "timelineHScroll")
                        }
                        .coordinateSpace(name: "timelineVScroll")
                        .onPreferenceChange(TimelineScrollOffsetPreferenceKey.self) { offset in
                            if abs(horizontalScrollOffset - offset.x) >= 0.25 {
                                horizontalScrollOffset = offset.x
                            }
                            if abs(verticalScrollOffset - offset.y) >= 0.25 {
                                verticalScrollOffset = offset.y
                            }
                        }
                        .frame(width: viewportWidth)
                        .overlay(alignment: .leading) {
                            KairoScrollEdgeFadeView(
                                edge: .leading,
                                intensity: leadingFadeIntensity
                            )
                        }
                        .overlay(alignment: .trailing) {
                            KairoScrollEdgeFadeView(
                                edge: .trailing,
                                intensity: trailingFadeIntensity
                            )
                        }
                        .overlay(alignment: .top) {
                            KairoScrollEdgeFadeView(
                                edge: .top,
                                intensity: topFadeIntensity
                            )
                        }
                        .overlay(alignment: .bottom) {
                            KairoScrollEdgeFadeView(
                                edge: .bottom,
                                intensity: bottomFadeIntensity
                            )
                        }
                        .padding(.horizontal, islandPadding)
                        .padding(.bottom, verticalInset)
                    }

                    // Full-height playhead synced to the transparent ruler and scrolled tracks
                    ZStack(alignment: .topLeading) {
                        TimelinePlayheadView(
                            space: space,
                            playheadMs: model.playheadMs,
                            totalHeight: visiblePlayheadHeight,
                            viewportWidth: viewportWidth,
                            scrollOffsetX: effectiveScrollOffset
                        ) { targetMs in
                            model.seek(toPlaybackMs: targetMs)
                        }
                    }
                    .frame(width: viewportWidth, height: visiblePlayheadHeight, alignment: .topLeading)
                    .coordinateSpace(name: "timelineViewport")
                    .padding(.horizontal, islandPadding)
                    .padding(.top, verticalInset)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(width: islandWidth, height: islandHeight)
            .kairoFloatingPanel()
            .padding(.horizontal, outerPadding)
            .padding(.bottom, outerPadding)
        }
        .frame(minHeight: LayoutTokens.Editor.timelineMinHeight)
    }

    private func handleClipTrimActiveChanged(isTrimming: Bool, currentDurationMs: Double) {
        if isTrimming {
            if frozenTimelineDurationMs == nil {
                frozenTimelineDurationMs = currentDurationMs
            }
        } else if reduceMotion {
            frozenTimelineDurationMs = nil
        } else {
            withAnimation(AnimationTokens.fastAnimation) {
                frozenTimelineDurationMs = nil
            }
        }
    }
}
