import Foundation
import XCTest
@testable import KairoKit

final class KairoKitTests: XCTestCase {
    func testCoreVersionAndSettingsRoundtrip() throws {
        XCTAssertEqual(KairoClient.apiVersion, 1)
        XCTAssertEqual(KairoClient.schemaVersion, 1)

        let settings = try KairoClient.loadSettingsEnvelope()
        XCTAssertEqual(settings.schemaVersion, 1)
    }

    func testSyntheticProjectEditorRoundtripFromSwift() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("kairo-swift-test-\(UUID().uuidString).glide")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let created = try KairoClient.makeSyntheticProject(
            at: tmpDir.path,
            durationSeconds: 1.5,
            width: 640,
            height: 360
        )
        XCTAssertEqual(created, tmpDir.path)

        let editor = try EditorHandle.open(packagePath: created)
        XCTAssertGreaterThan(editor.surfaceId(), 0)
        XCTAssertGreaterThan(editor.durationMs(), 1000.0)

        var env = try editor.loadProjectEnvelope()
        XCTAssertEqual(env.schemaVersion, 1)

        env.data["style"]?["padding"] = .number(28.0)
        try editor.commitProjectEnvelope(env, coalesce: false)
        XCTAssertTrue(editor.canUndo())

        let updated = try editor.loadProjectEnvelope()
        XCTAssertEqual(updated.data["style"]?["padding"]?.doubleValue, 28.0)

        editor.undo()
        XCTAssertTrue(editor.canRedo())
        editor.redo()
        XCTAssertTrue(editor.canUndo())

        let rgba = try editor.renderFrameRgba(playbackMs: 400.0, width: 320, height: 180)
        XCTAssertEqual(rgba.count, 320 * 180 * 4)
        XCTAssertTrue(rgba.contains(where: { $0 != 0 }))
    }
}
