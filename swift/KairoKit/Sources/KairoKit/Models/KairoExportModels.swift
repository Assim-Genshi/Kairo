import Foundation

public enum KairoExportFormat: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case mp4
    case gif

    public var label: String {
        switch self {
        case .mp4: return "MP4 Video"
        case .gif: return "Animated GIF"
        }
    }

    public var shortLabel: String {
        switch self {
        case .mp4: return "MP4"
        case .gif: return "GIF"
        }
    }
}

public enum KairoExportQuality: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case studio
    case social
    case web
    case webLow = "web-low"

    public var label: String {
        switch self {
        case .studio: return "Studio"
        case .social: return "Social"
        case .web: return "Web"
        case .webLow: return "Web (Low)"
        }
    }
}

public enum KairoExportCodec: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case h264
    case hevc
    case prores

    public var label: String {
        switch self {
        case .h264: return "H.264"
        case .hevc: return "HEVC"
        case .prores: return "ProRes 4444"
        }
    }
}

public struct KairoExportSettings: Codable, Equatable, Hashable, Sendable {
    public static let nativeHeight: UInt32 = 0
    public static let mp4Heights: [UInt32] = [0, 2160, 1440, 1080, 720]
    public static let gifHeights: [UInt32] = [480, 720, 1080]
    public static let mp4Fps: [UInt32] = [60, 50, 30, 25, 24, 20, 10]
    public static let gifFps: [UInt32] = [50, 30, 25, 20, 15, 10]

    public var format: KairoExportFormat
    public var height: UInt32
    public var fps: UInt32
    public var quality: KairoExportQuality
    public var codec: KairoExportCodec
    public var gifLoop: Bool
    public var targetMb: UInt32?

    public static let defaultValue = KairoExportSettings()

    public var supportsTargetSize: Bool {
        format == .mp4 && codec != .prores
    }

    public var fileExtension: String {
        switch format {
        case .gif: return "gif"
        case .mp4: return codec == .prores ? "mov" : "mp4"
        }
    }

    enum CodingKeys: String, CodingKey {
        case format
        case height
        case fps
        case quality
        case codec
        case gifLoop = "gif_loop"
        case targetMb = "target_mb"
    }

    public init(
        format: KairoExportFormat = .mp4,
        height: UInt32 = 0,
        fps: UInt32 = 60,
        quality: KairoExportQuality = .social,
        codec: KairoExportCodec = .h264,
        gifLoop: Bool = true,
        targetMb: UInt32? = nil
    ) {
        self.format = format
        self.height = height
        self.fps = fps
        self.quality = quality
        self.codec = codec
        self.gifLoop = gifLoop
        self.targetMb = targetMb
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.format = try c.decodeIfPresent(KairoExportFormat.self, forKey: .format) ?? .mp4
        self.height = try c.decodeIfPresent(UInt32.self, forKey: .height) ?? 0
        self.fps = try c.decodeIfPresent(UInt32.self, forKey: .fps) ?? 60
        self.quality = try c.decodeIfPresent(KairoExportQuality.self, forKey: .quality) ?? .social
        self.codec = try c.decodeIfPresent(KairoExportCodec.self, forKey: .codec) ?? .h264
        self.gifLoop = try c.decodeIfPresent(Bool.self, forKey: .gifLoop) ?? true
        self.targetMb = try c.decodeIfPresent(UInt32.self, forKey: .targetMb)
    }

    public static func heightLabel(_ h: UInt32) -> String {
        switch h {
        case 0: return "Native"
        case 2160: return "4K"
        default: return "\(h)p"
        }
    }
}
