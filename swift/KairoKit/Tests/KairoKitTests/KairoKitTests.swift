import Foundation
import XCTest
@testable import KairoKit

final class KairoKitTests: XCTestCase {
    func testCoreVersionAndSettingsRoundtrip() throws {
        XCTAssertEqual(KairoClient.apiVersion, 1)
        XCTAssertEqual(KairoClient.schemaVersion, 1)
        XCTAssertFalse(KairoClient.wallpapers().isEmpty)

        let settings = try KairoClient.loadSettingsEnvelope()
        XCTAssertEqual(settings.schemaVersion, 1)
    }

    func testSyntheticKairoProjectTypedRoundtripAndNewAPIs() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("kairo-swift-test-\(UUID().uuidString).kairo")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let created = try KairoClient.makeSyntheticProject(
            at: tmpDir.path,
            durationSeconds: 1.8,
            width: 640,
            height: 360
        )
        XCTAssertEqual(created, tmpDir.path)

        let editor = try EditorHandle.open(packagePath: created)
        XCTAssertGreaterThan(editor.surfaceId(), 0)
        XCTAssertGreaterThan(editor.durationMs(), 1000.0)

        let recording = try editor.loadRecordingSummary()
        XCTAssertEqual(recording.meta.screen.width, 640)
        XCTAssertEqual(recording.meta.screen.height, 360)

        var project = try editor.loadProject()
        project.style.padding = 24.0
        project.style.background = .gradient(
            angle: 135,
            stops: [
                KairoGradientStop(color: KairoHexColor(r: 18, g: 24, b: 48), position: 0),
                KairoGradientStop(color: KairoHexColor(r: 68, g: 46, b: 112), position: 1),
            ]
        )
        project.style.cursor.clickEffect = .ripple(strength: 0.9)
        project.style.aspect = .ratio(w: 16, h: 9)

        try editor.commitProject(project, coalesce: false, rebuildAudio: false)
        editor.flushAudioRebuild()
        XCTAssertTrue(editor.canUndo())

        let reloaded = try editor.loadProject()
        XCTAssertEqual(reloaded.style.padding, 24.0)
        XCTAssertEqual(reloaded.style.background, project.style.background)
        XCTAssertEqual(reloaded.style.cursor.clickEffect, .ripple(strength: 0.9))
        XCTAssertEqual(reloaded.style.aspect, .ratio(w: 16, h: 9))

        // Clear slices to verify ensureSlices() materializes an implicit full-length slice cleanly.
        var cleared = reloaded
        cleared.timeline.slices = []
        try editor.commitProject(cleared, coalesce: false, rebuildAudio: false)
        XCTAssertTrue(editor.ensureSlices())
        XCTAssertEqual(try editor.loadProject().timeline.slices.count, 1)

        editor.seekMs(ms: 800.0)
        editor.splitAtPlayhead()
        var afterSplit = try editor.loadProject()
        XCTAssertEqual(afterSplit.timeline.slices.count, 2)
        XCTAssertEqual(afterSplit.timeline.slices[1].cursorTransition, .glide(durationMs: 350.0))

        afterSplit.timeline.slices[1].cursorTransition = .glide(durationMs: 500.0)
        try editor.commitProject(afterSplit, coalesce: false, rebuildAudio: true)
        let afterTransition = try editor.loadProject()
        XCTAssertEqual(afterTransition.timeline.slices[1].cursorTransition, .glide(durationMs: 500.0))

        let links = editor.timeMapLinks()
        XCTAssertEqual(links.count, 2)

        let estimate = try editor.estimateExport(afterTransition.export)
        XCTAssertGreaterThan(estimate.outputWidth, 0)
        XCTAssertGreaterThan(estimate.outputHeight, 0)
        XCTAssertGreaterThan(estimate.durationSecs, 1.0)

        editor.undo()
        XCTAssertTrue(editor.canRedo())
        editor.redo()
        XCTAssertTrue(editor.canUndo())

        let rgba = try editor.renderFrameRgba(playbackMs: 400.0, width: 320, height: 180)
        XCTAssertEqual(rgba.count, 320 * 180 * 4)
        XCTAssertTrue(rgba.contains(where: { $0 != 0 }))
    }

    func testWallpaperThumbnailPngRenders() throws {
        let wallpapers = KairoClient.wallpapers()
        guard let first = wallpapers.first else {
            return XCTFail("Expected built-in wallpapers")
        }
        let png = try KairoClient.wallpaperThumbnailPng(id: first.id, width: 80, height: 50)
        XCTAssertGreaterThan(png.count, 100)
    }
}
