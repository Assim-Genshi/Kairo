import Foundation
@_exported import KairoCoreBindings

/// High-level Swift facade over `KairoCoreBindings` for clean SwiftUI integration.
public enum KairoClient {
    public static var apiVersion: UInt32 { KairoCoreBindings.apiVersion() }
    public static var schemaVersion: UInt32 { KairoCoreBindings.schemaVersion() }
    public static var isLightMode: Bool { KairoCoreBindings.isLightMode() }
    public static var defaultProjectsDirectory: String { KairoCoreBindings.defaultProjectsDir() }

    public static func permissions() -> PermissionsDto {
        permissionsStatus()
    }

    public static func request(_ kind: PermissionKind) -> PermissionsDto {
        requestPermission(kind: kind)
    }

    public static func devices() -> DevicesDto {
        refreshDevices()
    }

    public static func pickableWindows() -> [PickableWindowDto] {
        listPickableWindows()
    }

    public static func displayFrames() -> [DisplayFrameDto] {
        listDisplayFrames()
    }

    public static func projects(in dir: String? = nil) -> [ProjectSummaryDto] {
        scanProjects(dir: dir ?? defaultProjectsDirectory)
    }

    public static func loadSettingsEnvelope() throws -> KairoEnvelope<JSONValue> {
        let json = try loadSettingsJson()
        return try JSONDecoder().decode(KairoEnvelope<JSONValue>.self, from: Data(json.utf8))
    }

    public static func saveSettingsEnvelope(_ envelope: KairoEnvelope<JSONValue>) throws {
        let data = try JSONEncoder().encode(envelope)
        guard let json = String(data: data, encoding: .utf8) else { return }
        try saveSettingsJson(json: json)
    }

    public static func makeSyntheticProject(
        at outputPath: String,
        durationSeconds: Double = 3.0,
        width: UInt32 = 1280,
        height: UInt32 = 720
    ) throws -> String {
        try createSyntheticProject(
            outputPath: outputPath,
            durationSecs: durationSeconds,
            width: width,
            height: height
        )
    }
}

/// Convenience helpers on `EditorHandle` for JSON `KairoEnvelope` round-tripping.
public extension EditorHandle {
    func loadProjectEnvelope() throws -> KairoEnvelope<JSONValue> {
        let json = try projectJson()
        return try JSONDecoder().decode(KairoEnvelope<JSONValue>.self, from: Data(json.utf8))
    }

    func commitProjectEnvelope(_ envelope: KairoEnvelope<JSONValue>, coalesce: Bool = false) throws {
        let data = try JSONEncoder().encode(envelope)
        guard let json = String(data: data, encoding: .utf8) else { return }
        try commitProjectJson(json: json, coalesce: coalesce)
    }
}
