import CoreGraphics
import Foundation
import XCTest
import KairoDesignSystem
@testable import KairoFeatures
import KairoKit

@MainActor
final class EditorTimelineTests: XCTestCase {
    func testCoordinateSpaceProjectsAcrossCutsAndSpeedRamps() {
        // Clip 1: source [0..2000] at 1x -> playback [0..2000]
        // Cut:    source [2000..4000] omitted
        // Clip 2: source [4000..8000] at 2x -> playback [2000..4000]
        let links = [
            TimeMapLinkDto(pbStart: 0, pbEnd: 2000, srcStart: 0, srcEnd: 2000, speed: 1.0, sliceIndex: 0),
            TimeMapLinkDto(pbStart: 2000, pbEnd: 4000, srcStart: 4000, srcEnd: 8000, speed: 2.0, sliceIndex: 1),
        ]
        let space = TimelineCoordinateSpace(durationMs: 4000, contentWidth: 800, links: links)

        XCTAssertEqual(space.playbackMs(forSourceMs: 1000), 1000, accuracy: 0.01)
        XCTAssertEqual(space.playbackMs(forSourceMs: 3000), 2000, accuracy: 0.01)
        XCTAssertEqual(space.playbackMs(forSourceMs: 6000), 3000, accuracy: 0.01)
        XCTAssertEqual(space.sourceMs(forPlaybackMs: 3000), 6000, accuracy: 0.01)
        XCTAssertEqual(space.x(forPlaybackMs: 2000), 400, accuracy: 0.01)
        XCTAssertEqual(space.playbackMs(forX: 600), 3000, accuracy: 0.01)
    }

    func testSliceTrimBoundsAndSnapshotTrimPreventOverlapAndExceedingSource() {
        let slices = [
            KairoSlice(id: 1, start: 500, end: 2500),
            KairoSlice(id: 2, start: 4000, end: 7000),
        ]
        let firstBounds = TimelineCoordinateSpace.sliceTrimBounds(at: 0, in: slices, sourceDurationMs: 10_000)
        XCTAssertEqual(firstBounds, 0...4000)

        let secondBounds = TimelineCoordinateSpace.sliceTrimBounds(at: 1, in: slices, sourceDurationMs: 10_000)
        XCTAssertEqual(secondBounds, 2500...10_000)

        // Attempt to extend right edge of slice 1 past slice 2's start (4000) -> clamped to 4000.
        let clampedRight = TimelineCoordinateSpace.trimmedRange(
            initialStart: 500,
            initialEnd: 2500,
            edge: .right,
            deltaMs: 5000,
            bounds: firstBounds,
            minLengthMs: 120
        )
        XCTAssertEqual(clampedRight.start, 500)
        XCTAssertEqual(clampedRight.end, 4000)

        // Attempt to collapse left edge past minLengthMs -> clamped cleanly.
        let clampedMin = TimelineCoordinateSpace.trimmedRange(
            initialStart: 500,
            initialEnd: 2500,
            edge: .left,
            deltaMs: 3000,
            bounds: firstBounds,
            minLengthMs: 120
        )
        XCTAssertEqual(clampedMin.start, 2380)
        XCTAssertEqual(clampedMin.end, 2500)
    }

    func testSnapEngineSnapsWithinPixelThresholdOnly() {
        let space = TimelineCoordinateSpace(durationMs: 10_000, contentWidth: 1000, links: [])
        // 10 ms per px, threshold 7 px -> 70 ms window.
        let snapped = TimelineSnapEngine.snap(
            candidateMs: 2050,
            targetsMs: [0, 2000, 5000],
            in: space,
            thresholdPx: 7
        )
        XCTAssertTrue(snapped.didSnap)
        XCTAssertEqual(snapped.valueMs, 2000)

        let missed = TimelineSnapEngine.snap(
            candidateMs: 2150,
            targetsMs: [0, 2000, 5000],
            in: space,
            thresholdPx: 7
        )
        XCTAssertFalse(missed.didSnap)
        XCTAssertEqual(missed.valueMs, 2150)
    }

    func testMaskLaneStackingAssignsDistinctLanesForOverlappingMasks() {
        let masks = [
            KairoMask(id: 1, start: 0, end: 2000),
            KairoMask(id: 2, start: 1000, end: 3000),
            KairoMask(id: 3, start: 2100, end: 4000),
        ]
        let placed = TimelineMaskTrackView.computeLanes(for: masks)
        let byID = Dictionary(uniqueKeysWithValues: placed.map { ($0.mask.id, $0.lane) })
        XCTAssertEqual(byID[1], 0)
        XCTAssertEqual(byID[2], 1)
        XCTAssertEqual(byID[3], 0)
    }

    func testTimecodeFormatterOutputsConsistentStrings() {
        XCTAssertEqual(EditorTimecodeFormatter.timecode(ms: 0), "00:00.0")
        XCTAssertEqual(EditorTimecodeFormatter.timecode(ms: 65_430), "01:05.4")
        XCTAssertEqual(EditorTimecodeFormatter.rulerTick(ms: 15_000), "0:15")
        XCTAssertEqual(EditorTimecodeFormatter.rulerPaddedTick(ms: 0), "00:00")
        XCTAssertEqual(EditorTimecodeFormatter.rulerPaddedTick(ms: 5_000), "00:05")
        XCTAssertEqual(EditorTimecodeFormatter.rulerPaddedTick(ms: 62_500, includeTenths: true), "01:02.5")
        XCTAssertEqual(EditorTimecodeFormatter.compactDuration(ms: 74_000), "1m 14s")
    }

    func testRulerLayoutPlacesCenteredDotsWithoutCollidingWithLabels() {
        let space = TimelineCoordinateSpace(durationMs: 20_000, contentWidth: 800, links: [])
        let layout = TimelineRulerView.layoutMarks(for: space)

        XCTAssertGreaterThanOrEqual(layout.labels.count, 3)
        XCTAssertFalse(layout.dotPositionsX.isEmpty)

        for dotX in layout.dotPositionsX {
            for label in layout.labels {
                XCTAssertGreaterThanOrEqual(
                    abs(dotX - label.x),
                    24,
                    "Ruler dot at \(dotX) should not collide with label at \(label.x)"
                )
            }
        }
    }

    func testClipThumbnailLoaderDecodesLowResFrameInBackground() async throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("kairo-clip-thumb-test-\(UUID().uuidString).kairo")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let path = try KairoClient.makeSyntheticProject(
            at: tmpDir.path,
            durationSeconds: 1.5,
            width: 640,
            height: 360
        )
        let loader = TimelineClipThumbnailLoader(
            packagePath: path,
            screenFile: "screen.mov",
            maxDimension: 120
        )

        let first = await loader.thumbnail(forSourceMs: 0)
        let image = try XCTUnwrap(first)
        XCTAssertLessThanOrEqual(image.width, 120)
        XCTAssertLessThanOrEqual(image.height, 120)
        XCTAssertGreaterThan(image.width, 0)

        let cached = await loader.thumbnail(forSourceMs: 20)
        XCTAssertNotNil(cached)
        await loader.cancelAll()
    }

    func testEditorModelEndToEndWithSyntheticKairoPackage() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("kairo-editor-model-test-\(UUID().uuidString).kairo")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let path = try KairoClient.makeSyntheticProject(
            at: tmpDir.path,
            durationSeconds: 1.8,
            width: 640,
            height: 360
        )
        let model = try EditorModel(packagePath: path, isFreshRecording: true)
        defer { model.shutdown() }

        XCTAssertGreaterThan(model.surfaceId, 0)
        XCTAssertGreaterThan(model.durationMs, 1000)

        model.mutateProject(rebuildAudio: false) { draft in
            draft.style.padding = 18
        }
        XCTAssertEqual(model.project.style.padding, 18)
        XCTAssertTrue(model.canUndo)

        model.seek(toPlaybackMs: 700)
        model.splitAtPlayhead()
        XCTAssertEqual(model.project.timeline.slices.count, 2)
        XCTAssertEqual(model.project.timeline.slices[1].cursorTransition, .glide(durationMs: 350))

        model.undo()
        XCTAssertTrue(model.canRedo)
    }

    func testCompactTrackHeightMatchesVideoTrackHeightMinusTen() {
        XCTAssertEqual(
            LayoutTokens.Editor.timelineCompactTrackHeight,
            LayoutTokens.Editor.timelineTrackHeight - 10
        )
        XCTAssertEqual(TimelineTrackStyle.zoom.rowHeight, LayoutTokens.Editor.timelineTrackHeight - 10)
        XCTAssertEqual(TimelineTrackStyle.mask.rowHeight, LayoutTokens.Editor.timelineTrackHeight - 10)
        XCTAssertEqual(TimelineTrackStyle.voiceOver.rowHeight, LayoutTokens.Editor.timelineTrackHeight - 10)
        XCTAssertEqual(TimelineTrackStyle.layout.rowHeight, LayoutTokens.Editor.timelineTrackHeight - 10)

        let expectedHeight =
            LayoutTokens.Editor.timelineRulerHeight
            + LayoutTokens.Editor.timelineRulerBottomGap
            + LayoutTokens.Editor.timelineTrackHeight
            + (LayoutTokens.Editor.timelineCompactTrackHeight * 3)
            + (SpacingTokens.xs * 2)
            + LayoutTokens.FloatingPanel.outerPadding
        XCTAssertEqual(LayoutTokens.Editor.timelineDefaultHeight, expectedHeight)
    }

    func testGhostPlacementCentersClampsShrinksAndHidesOverExistingBlocks() throws {
        let space = TimelineCoordinateSpace(durationMs: 10_000, contentWidth: 1_000, links: [])

        // Open space: centers 2500ms zoom around 5000ms -> [3750, 6250]
        let centered = try XCTUnwrap(
            TimelineGhostPlacement.resolve(
                hoverX: 500,
                space: space,
                sourceDurationMs: 10_000,
                occupiedSourceRanges: [],
                defaultDurationMs: TimelineGhostPlacement.defaultZoomDurationMs,
                minLengthMs: KairoZoom.minLengthMs
            )
        )
        XCTAssertEqual(centered.sourceStart, 3_750, accuracy: 0.01)
        XCTAssertEqual(centered.sourceEnd, 6_250, accuracy: 0.01)

        // Near leading edge: clamps flush to 0 -> [0, 2500]
        let leadingClamped = try XCTUnwrap(
            TimelineGhostPlacement.resolve(
                hoverX: 40,
                space: space,
                sourceDurationMs: 10_000,
                occupiedSourceRanges: [],
                defaultDurationMs: TimelineGhostPlacement.defaultZoomDurationMs,
                minLengthMs: KairoZoom.minLengthMs
            )
        )
        XCTAssertEqual(leadingClamped.sourceStart, 0, accuracy: 0.01)
        XCTAssertEqual(leadingClamped.sourceEnd, 2_500, accuracy: 0.01)

        // Directly over an existing block [2000, 4000] -> suppressed
        let overExisting = TimelineGhostPlacement.resolve(
            hoverX: 300,
            space: space,
            sourceDurationMs: 10_000,
            occupiedSourceRanges: [(2_000, 4_000)],
            defaultDurationMs: TimelineGhostPlacement.defaultZoomDurationMs,
            minLengthMs: KairoZoom.minLengthMs
        )
        XCTAssertNil(overExisting)

        // Tight gap [4000, 5500] (1500ms >= 1000ms min) -> shrinks to exact gap
        let tightGap = try XCTUnwrap(
            TimelineGhostPlacement.resolve(
                hoverX: 475,
                space: space,
                sourceDurationMs: 10_000,
                occupiedSourceRanges: [(2_000, 4_000), (5_500, 8_000)],
                defaultDurationMs: TimelineGhostPlacement.defaultZoomDurationMs,
                minLengthMs: KairoZoom.minLengthMs
            )
        )
        XCTAssertEqual(tightGap.sourceStart, 4_000, accuracy: 0.01)
        XCTAssertEqual(tightGap.sourceEnd, 5_500, accuracy: 0.01)

        // Too-small gap [4000, 4600] (600ms < 1000ms min) -> suppressed
        let tooTight = TimelineGhostPlacement.resolve(
            hoverX: 430,
            space: space,
            sourceDurationMs: 10_000,
            occupiedSourceRanges: [(2_000, 4_000), (4_600, 8_000)],
            defaultDurationMs: TimelineGhostPlacement.defaultZoomDurationMs,
            minLengthMs: KairoZoom.minLengthMs
        )
        XCTAssertNil(tooTight)
    }

    func testAddZoomAndMaskBySourceRangeInsertsSelectsAndKeepsPlayhead() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("kairo-ghost-insert-test-\(UUID().uuidString).kairo")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let path = try KairoClient.makeSyntheticProject(
            at: tmpDir.path,
            durationSeconds: 4.0,
            width: 640,
            height: 360
        )
        let model = try EditorModel(packagePath: path, isFreshRecording: true)
        defer { model.shutdown() }

        model.seek(toPlaybackMs: 500)
        let playheadBefore = model.playheadMs

        model.addZoom(sourceStart: 1_200, sourceEnd: 3_000)
        let zoom = try XCTUnwrap(model.project.timeline.zooms.last)
        XCTAssertEqual(zoom.start, 1_200, accuracy: 0.01)
        XCTAssertEqual(zoom.end, 3_000, accuracy: 0.01)
        XCTAssertEqual(model.selection, .zoom(zoom.id))
        XCTAssertEqual(model.playheadMs, playheadBefore, accuracy: 0.01)

        model.addMask(sourceStart: 800, sourceEnd: 2_600)
        let mask = try XCTUnwrap(model.project.timeline.masks.last)
        XCTAssertEqual(mask.start, 800, accuracy: 0.01)
        XCTAssertEqual(mask.end, 2_600, accuracy: 0.01)
        XCTAssertEqual(model.selection, .mask(mask.id))
        XCTAssertEqual(model.playheadMs, playheadBefore, accuracy: 0.01)

        model.undo()
        XCTAssertTrue(model.project.timeline.masks.isEmpty)
        XCTAssertTrue(model.canRedo)
    }

    func testPlaybackSpaceMovePreservesWidthAndNeverDisappearsAcrossCutsTrimAndSpeed() throws {
        // Cut in middle: Clip 1 src [1000..4000] at 1x -> pb [0..3000]
        //                Cut   src [4000..7000] omitted
        //                Clip 2 src [7000..11000] at 2x -> pb [3000..5000]
        let links = [
            TimeMapLinkDto(pbStart: 0, pbEnd: 3_000, srcStart: 1_000, srcEnd: 4_000, speed: 1.0, sliceIndex: 0),
            TimeMapLinkDto(pbStart: 3_000, pbEnd: 5_000, srcStart: 7_000, srcEnd: 11_000, speed: 2.0, sliceIndex: 1),
        ]
        let space = TimelineCoordinateSpace(durationMs: 5_000, contentWidth: 500, links: links)

        // Start with a 1500ms-wide block on Clip 1: pb [500..2000]
        // 1) Move across the cut seam onto Clip 2 (+2000ms playback) -> pb [2500..4000]
        let acrossCut = space.movedSourceRange(
            initialPlaybackStart: 500,
            initialPlaybackEnd: 2_000,
            deltaPlaybackMs: 2_000
        )
        let pbAcrossCut = try XCTUnwrap(space.playbackRange(sourceStart: acrossCut.start, sourceEnd: acrossCut.end))
        XCTAssertEqual(pbAcrossCut.start, 2_500, accuracy: 0.01)
        XCTAssertEqual(pbAcrossCut.end, 4_000, accuracy: 0.01)
        XCTAssertEqual(pbAcrossCut.end - pbAcrossCut.start, 1_500, accuracy: 0.01)

        // 2) Drag far past the trimmed right edge (+10_000ms) -> clamps cleanly at pb [3500..5000], never shrinks or vanishes
        let clampedRight = space.movedSourceRange(
            initialPlaybackStart: 500,
            initialPlaybackEnd: 2_000,
            deltaPlaybackMs: 10_000
        )
        let pbRight = try XCTUnwrap(space.playbackRange(sourceStart: clampedRight.start, sourceEnd: clampedRight.end))
        XCTAssertEqual(pbRight.start, 3_500, accuracy: 0.01)
        XCTAssertEqual(pbRight.end, 5_000, accuracy: 0.01)
        XCTAssertEqual(pbRight.end - pbRight.start, 1_500, accuracy: 0.01)

        // 3) Drag far past the trimmed left edge (-10_000ms) -> clamps cleanly at pb [0..1500]
        let clampedLeft = space.movedSourceRange(
            initialPlaybackStart: 500,
            initialPlaybackEnd: 2_000,
            deltaPlaybackMs: -10_000
        )
        let pbLeft = try XCTUnwrap(space.playbackRange(sourceStart: clampedLeft.start, sourceEnd: clampedLeft.end))
        XCTAssertEqual(pbLeft.start, 0, accuracy: 0.01)
        XCTAssertEqual(pbLeft.end, 1_500, accuracy: 0.01)

        // 4) Trim right edge onto 2x clip tracks playback delta 1:1
        let trimmedRight = space.trimmedSourceRange(
            initialSourceStart: 1_500,
            initialSourceEnd: 3_000,
            initialPlaybackStart: 500,
            initialPlaybackEnd: 2_000,
            edge: .right,
            deltaPlaybackMs: 2_000,
            minSourceLengthMs: 1_000
        )
        let pbTrimmed = try XCTUnwrap(space.playbackRange(sourceStart: trimmedRight.start, sourceEnd: trimmedRight.end))
        XCTAssertEqual(pbTrimmed.start, 500, accuracy: 0.01)
        XCTAssertEqual(pbTrimmed.end, 4_000, accuracy: 0.01)

        // 5) Voice-Over plays at 1x playback duration from its source anchor across cuts & 2x speed
        let voAcrossCut = space.movedVoiceOverSourceStart(
            initialPlaybackStart: 500,
            durationMs: 1_500,
            deltaPlaybackMs: 2_000
        )
        let voAcrossCutRange = try XCTUnwrap(
            space.voiceOverPlaybackRange(sourceStart: voAcrossCut.sourceStart, durationMs: 1_500)
        )
        XCTAssertEqual(voAcrossCutRange.start, 2_500, accuracy: 0.01)
        XCTAssertEqual(voAcrossCutRange.end, 4_000, accuracy: 0.01)
        XCTAssertEqual(voAcrossCutRange.end - voAcrossCutRange.start, 1_500, accuracy: 0.01)

        let voClampedRight = space.movedVoiceOverSourceStart(
            initialPlaybackStart: 500,
            durationMs: 1_500,
            deltaPlaybackMs: 10_000
        )
        let voClampedRightRange = try XCTUnwrap(
            space.voiceOverPlaybackRange(sourceStart: voClampedRight.sourceStart, durationMs: 1_500)
        )
        XCTAssertEqual(voClampedRightRange.start, 3_500, accuracy: 0.01)
        XCTAssertEqual(voClampedRightRange.end, 5_000, accuracy: 0.01)
        XCTAssertEqual(voClampedRightRange.end - voClampedRightRange.start, 1_500, accuracy: 0.01)
    }

    func testTimelineHeadroomExtendsByTwentyPercentAndFloorsAtMinimum() {
        // Short 4s video floors at 10s minimum timeline duration.
        XCTAssertEqual(
            TimelineCoordinateSpace.defaultTimelineDurationMs(forPlaybackMs: 4_000),
            LayoutTokens.Editor.timelineMinDurationMs,
            accuracy: 0.01
        )
        // Longer 20s video gets +20% trailing headroom -> 24s.
        let timelineMs = TimelineCoordinateSpace.defaultTimelineDurationMs(forPlaybackMs: 20_000)
        XCTAssertEqual(timelineMs, 24_000, accuracy: 0.01)

        let space = TimelineCoordinateSpace(
            durationMs: 20_000,
            timelineDurationMs: timelineMs,
            contentWidth: 1_200,
            links: []
        )
        XCTAssertEqual(space.playbackWidth, 1_000, accuracy: 0.01)
        // Clicking inside trailing headroom clamps playback seek cleanly to video end.
        XCTAssertEqual(space.playbackMs(forX: 1_150), 20_000, accuracy: 0.01)
        // Ruler renders dimmed marks in the trailing headroom past durationMs.
        let ruler = TimelineRulerView.layoutMarks(for: space)
        XCTAssertTrue(ruler.dots.contains(where: \.isBeyondPlayback))
        let wideSpace = TimelineCoordinateSpace(
            durationMs: 25_000,
            timelineDurationMs: TimelineCoordinateSpace.defaultTimelineDurationMs(forPlaybackMs: 25_000),
            contentWidth: 1_200,
            links: []
        )
        XCTAssertTrue(TimelineRulerView.layoutMarks(for: wideSpace).labels.contains(where: \.isBeyondPlayback))
        // Ghost placement stays suppressed in trailing empty headroom past playbackWidth.
        XCTAssertNil(
            TimelineGhostPlacement.resolve(
                hoverX: 1_100,
                space: space,
                sourceDurationMs: 20_000,
                occupiedSourceRanges: [],
                defaultDurationMs: TimelineGhostPlacement.defaultZoomDurationMs,
                minLengthMs: KairoZoom.minLengthMs
            )
        )
    }

    func testTrimEnforcesPlaybackMinimumAcrossCutsAndClampsSingleLaneNeighbors() throws {
        // Clip 1: src [0..3000] -> pb [0..3000], Cut: [3000..7000], Clip 2: src [7000..10000] -> pb [3000..6000]
        let links = [
            TimeMapLinkDto(pbStart: 0, pbEnd: 3_000, srcStart: 0, srcEnd: 3_000, speed: 1.0, sliceIndex: 0),
            TimeMapLinkDto(pbStart: 3_000, pbEnd: 6_000, srcStart: 7_000, srcEnd: 10_000, speed: 1.0, sliceIndex: 1),
        ]
        let space = TimelineCoordinateSpace(durationMs: 6_000, contentWidth: 600, links: links)

        // Block straddling the cut: src [2000..8500] -> pb [2000..4500] (2500ms visible playback).
        // Aggressively drag left edge way right (+5000ms) -> must preserve >= 1000ms visible playback!
        let trimmed = space.trimmedSourceRange(
            initialSourceStart: 2_000,
            initialSourceEnd: 8_500,
            initialPlaybackStart: 2_000,
            initialPlaybackEnd: 4_500,
            edge: .left,
            deltaPlaybackMs: 5_000,
            minSourceLengthMs: KairoZoom.minLengthMs,
            minPlaybackLengthMs: KairoZoom.minLengthMs
        )
        let pb = try XCTUnwrap(space.playbackRange(sourceStart: trimmed.start, sourceEnd: trimmed.end))
        XCTAssertGreaterThanOrEqual(pb.end - pb.start, KairoZoom.minLengthMs - 0.1)

        // Single-lane neighbor clamping prevents overlapping left [0..1500] and right [4800..6000] blocks.
        let bounds = TimelineCoordinateSpace.singleLanePlaybackBounds(
            forPlaybackRange: (2_000, 3_500),
            otherRanges: [(0, 1_500), (4_800, 6_000)],
            durationMs: 6_000
        )
        XCTAssertEqual(bounds, 1_500...4_800)

        let movedRight = space.movedSourceRange(
            initialPlaybackStart: 2_000,
            initialPlaybackEnd: 3_500,
            deltaPlaybackMs: 5_000,
            playbackBounds: bounds
        )
        let movedPb = try XCTUnwrap(space.playbackRange(sourceStart: movedRight.start, sourceEnd: movedRight.end))
        XCTAssertEqual(movedPb.start, 3_300, accuracy: 0.01)
        XCTAssertEqual(movedPb.end, 4_800, accuracy: 0.01)
    }

    func testVisualClipSeamGapAndUnsortedSliceBounds() {
        // Two 200pt clips meeting at x = 200 -> 24pt visual gap [188..212], outer edges flush.
        let left = TimelineCoordinateSpace.videoClipVisualFrame(
            sliceIndex: 0,
            sliceCount: 2,
            rawXStart: 0,
            rawXEnd: 200,
            seamGap: 24
        )
        let right = TimelineCoordinateSpace.videoClipVisualFrame(
            sliceIndex: 1,
            sliceCount: 2,
            rawXStart: 200,
            rawXEnd: 400,
            seamGap: 24
        )
        XCTAssertEqual(left.x, 0, accuracy: 0.01)
        XCTAssertEqual(left.width, 188, accuracy: 0.01)
        XCTAssertEqual(right.x, 212, accuracy: 0.01)
        XCTAssertEqual(right.width, 188, accuracy: 0.01)
        XCTAssertEqual(right.x - (left.x + left.width), 24, accuracy: 0.01)

        // Narrow interior clip never collapses below timelineBlockMinWidth.
        let narrow = TimelineCoordinateSpace.videoClipVisualFrame(
            sliceIndex: 1,
            sliceCount: 3,
            rawXStart: 100,
            rawXEnd: 118,
            seamGap: 24
        )
        XCTAssertGreaterThanOrEqual(narrow.width, LayoutTokens.Editor.timelineBlockMinWidth)

        // Unsorted slices array still computes accurate neighbor bounds.
        let unsortedSlices = [
            KairoSlice(id: 2, start: 4_000, end: 7_000),
            KairoSlice(id: 1, start: 500, end: 2_500),
        ]
        let boundsForSlice2 = TimelineCoordinateSpace.sliceTrimBounds(
            at: 0,
            in: unsortedSlices,
            sourceDurationMs: 10_000
        )
        XCTAssertEqual(boundsForSlice2, 2_500...10_000)
    }
}
