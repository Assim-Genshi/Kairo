import CoreGraphics
import Foundation
import XCTest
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
        XCTAssertEqual(EditorTimecodeFormatter.compactDuration(ms: 74_000), "1m 14s")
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
}
