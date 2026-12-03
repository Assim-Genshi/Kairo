import Foundation

/// Full editable Kairo project matching Rust's `kairo_engine::project::model::Project`.
public struct KairoProject: Codable, Equatable, Hashable, Sendable {
    public var version: UInt32
    public var id: String
    public var name: String
    public var createdMs: Int64
    public var updatedMs: Int64
    public var style: KairoStyle
    public var timeline: KairoTimeline
    public var export: KairoExportSettings

    public static let defaultValue = KairoProject()

    enum CodingKeys: String, CodingKey {
        case version
        case id
        case name
        case createdMs = "created_ms"
        case updatedMs = "updated_ms"
        case style
        case timeline
        case export
    }

    public init(
        version: UInt32 = 1,
        id: String = "",
        name: String = "Untitled",
        createdMs: Int64 = 0,
        updatedMs: Int64 = 0,
        style: KairoStyle = .defaultValue,
        timeline: KairoTimeline = .defaultValue,
        export: KairoExportSettings = .defaultValue
    ) {
        self.version = version
        self.id = id
        self.name = name
        self.createdMs = createdMs
        self.updatedMs = updatedMs
        self.style = style
        self.timeline = timeline
        self.export = export
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.version = try c.decodeIfPresent(UInt32.self, forKey: .version) ?? 1
        self.id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        self.name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Untitled"
        self.createdMs = try c.decodeIfPresent(Int64.self, forKey: .createdMs) ?? 0
        self.updatedMs = try c.decodeIfPresent(Int64.self, forKey: .updatedMs) ?? 0
        self.style = try c.decodeIfPresent(KairoStyle.self, forKey: .style) ?? .defaultValue
        self.timeline = try c.decodeIfPresent(KairoTimeline.self, forKey: .timeline) ?? .defaultValue
        self.export = try c.decodeIfPresent(KairoExportSettings.self, forKey: .export) ?? .defaultValue
    }
}

public enum KairoSourceKind: String, Codable, Equatable, Hashable, Sendable {
    case display
    case window
    case area
    case device
}

public struct KairoVideoTrack: Codable, Equatable, Hashable, Sendable {
    public var file: String
    public var width: UInt32
    public var height: UInt32
    public var fps: Double
    public var offsetMs: Double

    enum CodingKeys: String, CodingKey {
        case file
        case width
        case height
        case fps
        case offsetMs = "offset_ms"
    }

    public init(file: String = "", width: UInt32 = 0, height: UInt32 = 0, fps: Double = 60, offsetMs: Double = 0) {
        self.file = file
        self.width = width
        self.height = height
        self.fps = fps
        self.offsetMs = offsetMs
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.file = try c.decodeIfPresent(String.self, forKey: .file) ?? ""
        self.width = try c.decodeIfPresent(UInt32.self, forKey: .width) ?? 0
        self.height = try c.decodeIfPresent(UInt32.self, forKey: .height) ?? 0
        self.fps = try c.decodeIfPresent(Double.self, forKey: .fps) ?? 60
        self.offsetMs = try c.decodeIfPresent(Double.self, forKey: .offsetMs) ?? 0
    }
}

public struct KairoAudioTrack: Codable, Equatable, Hashable, Sendable {
    public var file: String
    public var track: Int

    public init(file: String = "", track: Int = 0) {
        self.file = file
        self.track = track
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.file = try c.decodeIfPresent(String.self, forKey: .file) ?? ""
        self.track = try c.decodeIfPresent(Int.self, forKey: .track) ?? 0
    }
}

public struct KairoRecordingMeta: Codable, Equatable, Hashable, Sendable {
    public var version: UInt32
    public var kind: KairoSourceKind
    public var durationMs: Double
    public var screen: KairoVideoTrack
    public var scale: Double
    public var bounds: KairoRect
    public var camera: KairoVideoTrack?
    public var mic: KairoAudioTrack?
    public var systemAudio: KairoAudioTrack?
    public var appName: String?
    public var createdMs: Int64

    enum CodingKeys: String, CodingKey {
        case version
        case kind
        case durationMs = "duration_ms"
        case screen
        case scale
        case bounds
        case camera
        case mic
        case systemAudio = "system_audio"
        case appName = "app_name"
        case createdMs = "created_ms"
    }

    public init(
        version: UInt32 = 1,
        kind: KairoSourceKind = .display,
        durationMs: Double = 0,
        screen: KairoVideoTrack = KairoVideoTrack(),
        scale: Double = 2.0,
        bounds: KairoRect = .unit,
        camera: KairoVideoTrack? = nil,
        mic: KairoAudioTrack? = nil,
        systemAudio: KairoAudioTrack? = nil,
        appName: String? = nil,
        createdMs: Int64 = 0
    ) {
        self.version = version
        self.kind = kind
        self.durationMs = durationMs
        self.screen = screen
        self.scale = scale
        self.bounds = bounds
        self.camera = camera
        self.mic = mic
        self.systemAudio = systemAudio
        self.appName = appName
        self.createdMs = createdMs
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.version = try c.decodeIfPresent(UInt32.self, forKey: .version) ?? 1
        self.kind = try c.decodeIfPresent(KairoSourceKind.self, forKey: .kind) ?? .display
        self.durationMs = try c.decodeIfPresent(Double.self, forKey: .durationMs) ?? 0
        self.screen = try c.decodeIfPresent(KairoVideoTrack.self, forKey: .screen) ?? KairoVideoTrack()
        self.scale = try c.decodeIfPresent(Double.self, forKey: .scale) ?? 2.0
        self.bounds = try c.decodeIfPresent(KairoRect.self, forKey: .bounds) ?? .unit
        self.camera = try c.decodeIfPresent(KairoVideoTrack.self, forKey: .camera)
        self.mic = try c.decodeIfPresent(KairoAudioTrack.self, forKey: .mic)
        self.systemAudio = try c.decodeIfPresent(KairoAudioTrack.self, forKey: .systemAudio)
        self.appName = try c.decodeIfPresent(String.self, forKey: .appName)
        self.createdMs = try c.decodeIfPresent(Int64.self, forKey: .createdMs) ?? 0
    }
}

public struct KairoTranscriptWord: Codable, Equatable, Hashable, Sendable {
    public var start: Double
    public var end: Double
    public var text: String

    public init(start: Double = 0, end: Double = 0, text: String = "") {
        self.start = start
        self.end = end
        self.text = text
    }
}

/// Read-only summary returned by `EditorHandle.recordingJson()`.
public struct KairoRecordingSummary: Codable, Equatable, Hashable, Sendable {
    public var meta: KairoRecordingMeta
    public var transcript: [KairoTranscriptWord]
    public var hasMouse: Bool
    public var keyCount: Int

    public static let empty = KairoRecordingSummary(
        meta: KairoRecordingMeta(),
        transcript: [],
        hasMouse: false,
        keyCount: 0
    )

    public var hasCamera: Bool { meta.camera != nil }
    public var hasMic: Bool { meta.mic != nil }
    public var hasSystemAudio: Bool { meta.systemAudio != nil }

    enum CodingKeys: String, CodingKey {
        case meta
        case transcript
        case hasMouse = "has_mouse"
        case keyCount = "key_count"
    }

    public init(
        meta: KairoRecordingMeta,
        transcript: [KairoTranscriptWord],
        hasMouse: Bool,
        keyCount: Int
    ) {
        self.meta = meta
        self.transcript = transcript
        self.hasMouse = hasMouse
        self.keyCount = keyCount
    }
}
