import Foundation

/// Cursor-only transition across a cut seam between two slices.
/// Matches Rust's `CursorTransition` (`#[serde(tag = "type", rename_all = "kebab-case")]`).
public enum KairoCursorTransition: Codable, Equatable, Hashable, Sendable {
    case none
    case glide(durationMs: Double)

    public static let defaultValue: KairoCursorTransition = .glide(durationMs: 350.0)

    public var isGlide: Bool {
        if case .glide = self { return true }
        return false
    }

    public var durationMs: Double {
        switch self {
        case .none: return 0
        case .glide(let ms): return ms
        }
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case durationMs = "duration_ms"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let type = try c.decode(String.self, forKey: .type)
        switch type {
        case "none":
            self = .none
        case "glide":
            let ms = try c.decodeIfPresent(Double.self, forKey: .durationMs) ?? 350.0
            self = .glide(durationMs: ms)
        default:
            self = .defaultValue
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .none:
            try c.encode("none", forKey: .type)
        case .glide(let durationMs):
            try c.encode("glide", forKey: .type)
            try c.encode(durationMs, forKey: .durationMs)
        }
    }
}

/// A kept segment of the source recording. Gaps between slices are cuts.
public struct KairoSlice: Codable, Equatable, Hashable, Sendable, Identifiable {
    public var id: UInt64
    public var start: Double
    public var end: Double
    public var speed: Double
    public var micVolume: Double
    public var systemVolume: Double
    public var hideCursor: Bool
    public var noSmoothing: Bool
    public var cursorTransition: KairoCursorTransition

    public var sourceLengthMs: Double { max(0, end - start) }
    public var playbackLengthMs: Double { sourceLengthMs / max(speed, 0.05) }

    enum CodingKeys: String, CodingKey {
        case id
        case start
        case end
        case speed
        case micVolume = "mic_volume"
        case systemVolume = "system_volume"
        case hideCursor = "hide_cursor"
        case noSmoothing = "no_smoothing"
        case cursorTransition = "cursor_transition"
    }

    public init(
        id: UInt64 = 0,
        start: Double = 0,
        end: Double = 0,
        speed: Double = 1.0,
        micVolume: Double = 1.0,
        systemVolume: Double = 1.0,
        hideCursor: Bool = false,
        noSmoothing: Bool = false,
        cursorTransition: KairoCursorTransition = .defaultValue
    ) {
        self.id = id
        self.start = start
        self.end = end
        self.speed = speed
        self.micVolume = micVolume
        self.systemVolume = systemVolume
        self.hideCursor = hideCursor
        self.noSmoothing = noSmoothing
        self.cursorTransition = cursorTransition
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(UInt64.self, forKey: .id) ?? 0
        self.start = try c.decodeIfPresent(Double.self, forKey: .start) ?? 0
        self.end = try c.decodeIfPresent(Double.self, forKey: .end) ?? 0
        self.speed = try c.decodeIfPresent(Double.self, forKey: .speed) ?? 1.0
        self.micVolume = try c.decodeIfPresent(Double.self, forKey: .micVolume) ?? 1.0
        self.systemVolume = try c.decodeIfPresent(Double.self, forKey: .systemVolume) ?? 1.0
        self.hideCursor = try c.decodeIfPresent(Bool.self, forKey: .hideCursor) ?? false
        self.noSmoothing = try c.decodeIfPresent(Bool.self, forKey: .noSmoothing) ?? false
        self.cursorTransition = try c.decodeIfPresent(KairoCursorTransition.self, forKey: .cursorTransition) ?? .defaultValue
    }
}

public enum KairoZoomMode: Codable, Equatable, Hashable, Sendable {
    case auto
    case manual(target: KairoVec2)
    case followMouse

    public enum Kind: String, CaseIterable, Hashable, Sendable {
        case auto
        case manual
        case followMouse

        public var label: String {
            switch self {
            case .auto: return "Auto"
            case .manual: return "Manual"
            case .followMouse: return "Follow Mouse"
            }
        }
    }

    public var kind: Kind {
        switch self {
        case .auto: return .auto
        case .manual: return .manual
        case .followMouse: return .followMouse
        }
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case target
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let type = try c.decode(String.self, forKey: .type)
        switch type {
        case "manual":
            let target = try c.decodeIfPresent(KairoVec2.self, forKey: .target) ?? .center
            self = .manual(target: target)
        case "follow-mouse":
            self = .followMouse
        default:
            self = .auto
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .auto:
            try c.encode("auto", forKey: .type)
        case .manual(let target):
            try c.encode("manual", forKey: .type)
            try c.encode(target, forKey: .target)
        case .followMouse:
            try c.encode("follow-mouse", forKey: .type)
        }
    }
}

public struct KairoZoom: Codable, Equatable, Hashable, Sendable, Identifiable {
    public static let minLengthMs: Double = 1000.0

    public var id: UInt64
    public var start: Double
    public var end: Double
    public var scale: Double
    public var mode: KairoZoomMode
    public var snapEdges: Double
    public var instant: Bool
    public var disabled: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case start
        case end
        case scale
        case mode
        case snapEdges = "snap_edges"
        case instant
        case disabled
    }

    public init(
        id: UInt64 = 0,
        start: Double = 0,
        end: Double = 0,
        scale: Double = 2.0,
        mode: KairoZoomMode = .auto,
        snapEdges: Double = 0.25,
        instant: Bool = false,
        disabled: Bool = false
    ) {
        self.id = id
        self.start = start
        self.end = end
        self.scale = scale
        self.mode = mode
        self.snapEdges = snapEdges
        self.instant = instant
        self.disabled = disabled
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(UInt64.self, forKey: .id) ?? 0
        self.start = try c.decodeIfPresent(Double.self, forKey: .start) ?? 0
        self.end = try c.decodeIfPresent(Double.self, forKey: .end) ?? 0
        self.scale = try c.decodeIfPresent(Double.self, forKey: .scale) ?? 2.0
        self.mode = try c.decodeIfPresent(KairoZoomMode.self, forKey: .mode) ?? .auto
        self.snapEdges = try c.decodeIfPresent(Double.self, forKey: .snapEdges) ?? 0.25
        self.instant = try c.decodeIfPresent(Bool.self, forKey: .instant) ?? false
        self.disabled = try c.decodeIfPresent(Bool.self, forKey: .disabled) ?? false
    }
}

public enum KairoLayoutKind: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case both
    case screenOnly = "screen-only"
    case cameraOnly = "camera-only"

    public var label: String {
        switch self {
        case .both: return "Both"
        case .screenOnly: return "Screen Only"
        case .cameraOnly: return "Camera Only"
        }
    }
}

public struct KairoLayoutRange: Codable, Equatable, Hashable, Sendable, Identifiable {
    public var id: UInt64
    public var start: Double
    public var end: Double
    public var kind: KairoLayoutKind
    public var cameraSize: Double?
    public var cameraPosition: KairoVec2?

    enum CodingKeys: String, CodingKey {
        case id
        case start
        case end
        case kind
        case cameraSize = "camera_size"
        case cameraPosition = "camera_position"
    }

    public init(
        id: UInt64 = 0,
        start: Double = 0,
        end: Double = 0,
        kind: KairoLayoutKind = .both,
        cameraSize: Double? = nil,
        cameraPosition: KairoVec2? = nil
    ) {
        self.id = id
        self.start = start
        self.end = end
        self.kind = kind
        self.cameraSize = cameraSize
        self.cameraPosition = cameraPosition
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(UInt64.self, forKey: .id) ?? 0
        self.start = try c.decodeIfPresent(Double.self, forKey: .start) ?? 0
        self.end = try c.decodeIfPresent(Double.self, forKey: .end) ?? 0
        self.kind = try c.decodeIfPresent(KairoLayoutKind.self, forKey: .kind) ?? .both
        self.cameraSize = try c.decodeIfPresent(Double.self, forKey: .cameraSize)
        self.cameraPosition = try c.decodeIfPresent(KairoVec2.self, forKey: .cameraPosition)
    }
}

public enum KairoMaskKind: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case blur
    case pixelate
    case highlight

    public var label: String {
        switch self {
        case .blur: return "Blur"
        case .pixelate: return "Pixelate"
        case .highlight: return "Highlight"
        }
    }

    public var defaultAmount: Double {
        switch self {
        case .blur: return 16.0
        case .pixelate: return 14.0
        case .highlight: return 0.6
        }
    }
}

public struct KairoMask: Codable, Equatable, Hashable, Sendable, Identifiable {
    public static let minLengthMs: Double = 300.0

    public var id: UInt64
    public var start: Double
    public var end: Double
    public var kind: KairoMaskKind
    public var rect: KairoRect
    public var amount: Double
    public var radius: Double

    public init(
        id: UInt64 = 0,
        start: Double = 0,
        end: Double = 0,
        kind: KairoMaskKind = .blur,
        rect: KairoRect = KairoRect(x: 0.35, y: 0.35, w: 0.3, h: 0.3),
        amount: Double = 16.0,
        radius: Double = 10.0
    ) {
        self.id = id
        self.start = start
        self.end = end
        self.kind = kind
        self.rect = rect
        self.amount = amount
        self.radius = radius
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(UInt64.self, forKey: .id) ?? 0
        self.start = try c.decodeIfPresent(Double.self, forKey: .start) ?? 0
        self.end = try c.decodeIfPresent(Double.self, forKey: .end) ?? 0
        self.kind = try c.decodeIfPresent(KairoMaskKind.self, forKey: .kind) ?? .blur
        self.rect = try c.decodeIfPresent(KairoRect.self, forKey: .rect) ?? KairoRect(x: 0.35, y: 0.35, w: 0.3, h: 0.3)
        self.amount = try c.decodeIfPresent(Double.self, forKey: .amount) ?? 16.0
        self.radius = try c.decodeIfPresent(Double.self, forKey: .radius) ?? 10.0
    }
}

public struct KairoVoiceOver: Codable, Equatable, Hashable, Sendable, Identifiable {
    public var id: UInt64
    public var file: String
    public var start: Double
    public var duration: Double
    public var volume: Double

    public var end: Double { start + duration }

    public init(id: UInt64 = 0, file: String = "", start: Double = 0, duration: Double = 0, volume: Double = 1.0) {
        self.id = id
        self.file = file
        self.start = start
        self.duration = duration
        self.volume = volume
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(UInt64.self, forKey: .id) ?? 0
        self.file = try c.decodeIfPresent(String.self, forKey: .file) ?? ""
        self.start = try c.decodeIfPresent(Double.self, forKey: .start) ?? 0
        self.duration = try c.decodeIfPresent(Double.self, forKey: .duration) ?? 0
        self.volume = try c.decodeIfPresent(Double.self, forKey: .volume) ?? 1.0
    }
}

public struct KairoTimeline: Codable, Equatable, Hashable, Sendable {
    public var slices: [KairoSlice]
    public var zooms: [KairoZoom]
    public var layouts: [KairoLayoutRange]
    public var masks: [KairoMask]
    public var voiceovers: [KairoVoiceOver]
    public var nextId: UInt64

    public static let defaultValue = KairoTimeline()

    enum CodingKeys: String, CodingKey {
        case slices
        case zooms
        case layouts
        case masks
        case voiceovers
        case nextId = "next_id"
    }

    public init(
        slices: [KairoSlice] = [],
        zooms: [KairoZoom] = [],
        layouts: [KairoLayoutRange] = [],
        masks: [KairoMask] = [],
        voiceovers: [KairoVoiceOver] = [],
        nextId: UInt64 = 0
    ) {
        self.slices = slices
        self.zooms = zooms
        self.layouts = layouts
        self.masks = masks
        self.voiceovers = voiceovers
        self.nextId = nextId
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.slices = try c.decodeIfPresent([KairoSlice].self, forKey: .slices) ?? []
        self.zooms = try c.decodeIfPresent([KairoZoom].self, forKey: .zooms) ?? []
        self.layouts = try c.decodeIfPresent([KairoLayoutRange].self, forKey: .layouts) ?? []
        self.masks = try c.decodeIfPresent([KairoMask].self, forKey: .masks) ?? []
        self.voiceovers = try c.decodeIfPresent([KairoVoiceOver].self, forKey: .voiceovers) ?? []
        self.nextId = try c.decodeIfPresent(UInt64.self, forKey: .nextId) ?? 0
    }

    public mutating func allocateId() -> UInt64 {
        nextId += 1
        return nextId
    }
}
