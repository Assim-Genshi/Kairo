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

    public static func projectPreviewURL(for packagePath: String) -> URL {
        URL(fileURLWithPath: packagePath, isDirectory: true).appendingPathComponent("preview.jpg")
    }

    public static func projectThumbnailPng(path: String, maxWidth: UInt32 = 640) throws -> Data {
        try renderProjectThumbnailPng(path: path, maxWidth: maxWidth)
    }

    public static func deleteProject(at path: String) throws {
        try KairoCoreBindings.deleteProject(path: path)
    }

    @discardableResult
    public static func renameProject(at path: String, to newName: String) throws -> String {
        try KairoCoreBindings.renameProject(path: path, newName: newName)
    }

    public static func wallpapers() -> [WallpaperDto] {
        listWallpapers()
    }

    public static func wallpaperThumbnailPng(id: String, width: UInt32 = 160, height: UInt32 = 100) throws -> Data {
        try renderWallpaperThumbnailPng(id: id, width: width, height: height)
    }

    public static func presets() -> [PresetDto] {
        listPresets()
    }

    @discardableResult
    public static func savePreset(name: String, style: KairoStyle, packageDir: String? = nil) throws -> PresetDto {
        let data = try JSONEncoder().encode(style)
        let json = String(decoding: data, as: UTF8.self)
        return try savePresetStyleJson(name: name, styleJson: json, packageDir: packageDir)
    }

    public static func setDefaultPreset(name: String?) throws {
        try KairoCoreBindings.setDefaultPreset(name: name)
    }

    public static func deletePreset(name: String) throws {
        try KairoCoreBindings.deletePreset(name: name)
    }

    public static func whisperModels() -> [WhisperModelDto] {
        KairoCoreBindings.whisperModels()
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

/// Convenience helpers on `EditorHandle` for strongly-typed and JSON round-tripping.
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

    func loadProject() throws -> KairoProject {
        let json = try projectJson()
        let envelope = try JSONDecoder().decode(KairoEnvelope<KairoProject>.self, from: Data(json.utf8))
        return envelope.data
    }

    func commitProject(
        _ project: KairoProject,
        coalesce: Bool = false,
        rebuildAudio: Bool = true
    ) throws {
        let envelope = KairoEnvelope(schemaVersion: KairoClient.schemaVersion, data: project)
        let data = try JSONEncoder().encode(envelope)
        let json = String(decoding: data, as: UTF8.self)
        try commitProjectJsonWithOptions(json: json, coalesce: coalesce, rebuildAudio: rebuildAudio)
    }

    func loadRecordingSummary() throws -> KairoRecordingSummary {
        let json = try recordingJson()
        return try JSONDecoder().decode(KairoRecordingSummary.self, from: Data(json.utf8))
    }

    func estimateExport(_ settings: KairoExportSettings?) throws -> ExportEstimateDto {
        let settingsJson: String?
        if let settings {
            let data = try JSONEncoder().encode(settings)
            settingsJson = String(decoding: data, as: UTF8.self)
        } else {
            settingsJson = nil
        }
        return try estimateExport(settingsJson: settingsJson)
    }

    func startExport(settings: KairoExportSettings?, outputPath: String? = nil) throws -> String {
        let settingsJson: String?
        if let settings {
            let data = try JSONEncoder().encode(settings)
            settingsJson = String(decoding: data, as: UTF8.self)
        } else {
            settingsJson = nil
        }
        return try startExport(settingsJson: settingsJson, outputPath: outputPath)
    }
}
