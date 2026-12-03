import Foundation

/// Tuple `(Color, f64)` serialized in JSON as `["#rrggbb", 0.5]`.
public struct KairoGradientStop: Codable, Equatable, Hashable, Sendable {
    public var color: KairoHexColor
    public var position: Double

    public init(color: KairoHexColor, position: Double) {
        self.color = color
        self.position = position
    }

    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        self.color = try container.decode(KairoHexColor.self)
        self.position = try container.decode(Double.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.unkeyedContainer()
        try container.encode(color)
        try container.encode(position)
    }
}

/// Curated gradient preset matching Glide's built-in gradient swatches.
public struct KairoGradientPreset: Equatable, Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let angle: Double
    public let stops: [KairoGradientStop]

    public var background: KairoBackground {
        .gradient(angle: angle, stops: stops)
    }

    public static let all: [KairoGradientPreset] = [
        KairoGradientPreset(
            id: "midnight",
            name: "Midnight",
            angle: 135,
            stops: [
                KairoGradientStop(color: KairoHexColor(r: 18, g: 24, b: 48), position: 0),
                KairoGradientStop(color: KairoHexColor(r: 68, g: 46, b: 112), position: 1),
            ]
        ),
        KairoGradientPreset(
            id: "sunset",
            name: "Sunset",
            angle: 135,
            stops: [
                KairoGradientStop(color: KairoHexColor(r: 255, g: 112, b: 92), position: 0),
                KairoGradientStop(color: KairoHexColor(r: 132, g: 64, b: 178), position: 1),
            ]
        ),
        KairoGradientPreset(
            id: "ocean",
            name: "Ocean",
            angle: 135,
            stops: [
                KairoGradientStop(color: KairoHexColor(r: 15, g: 76, b: 129), position: 0),
                KairoGradientStop(color: KairoHexColor(r: 46, g: 184, b: 172), position: 1),
            ]
        ),
        KairoGradientPreset(
            id: "aurora",
            name: "Aurora",
            angle: 140,
            stops: [
                KairoGradientStop(color: KairoHexColor(r: 20, g: 30, b: 48), position: 0),
                KairoGradientStop(color: KairoHexColor(r: 36, g: 123, b: 160), position: 0.55),
                KairoGradientStop(color: KairoHexColor(r: 112, g: 214, b: 192), position: 1),
            ]
        ),
        KairoGradientPreset(
            id: "peach",
            name: "Peach",
            angle: 125,
            stops: [
                KairoGradientStop(color: KairoHexColor(r: 255, g: 205, b: 178), position: 0),
                KairoGradientStop(color: KairoHexColor(r: 229, g: 152, b: 155), position: 0.5),
                KairoGradientStop(color: KairoHexColor(r: 109, g: 104, b: 117), position: 1),
            ]
        ),
        KairoGradientPreset(
            id: "graphite",
            name: "Graphite",
            angle: 180,
            stops: [
                KairoGradientStop(color: KairoHexColor(r: 44, g: 47, b: 54), position: 0),
                KairoGradientStop(color: KairoHexColor(r: 20, g: 22, b: 26), position: 1),
            ]
        ),
    ]
}

/// Tagged enum matching Rust's `Background` (`#[serde(tag = "type", rename_all = "kebab-case")]`).
public enum KairoBackground: Codable, Equatable, Hashable, Sendable {
    case wallpaper(id: String)
    case gradient(angle: Double, stops: [KairoGradientStop])
    case color(color: KairoHexColor)
    case image(path: String)

    public static let defaultValue: KairoBackground = .wallpaper(id: "aurora")

    public enum Kind: String, CaseIterable, Hashable, Sendable {
        case wallpaper
        case gradient
        case color
        case image

        public var label: String {
            switch self {
            case .wallpaper: return "Wallpaper"
            case .gradient: return "Gradient"
            case .color: return "Color"
            case .image: return "Image"
            }
        }
    }

    public var kind: Kind {
        switch self {
        case .wallpaper: return .wallpaper
        case .gradient: return .gradient
        case .color: return .color
        case .image: return .image
        }
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case id
        case angle
        case stops
        case color
        case path
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "wallpaper":
            let id = try container.decode(String.self, forKey: .id)
            self = .wallpaper(id: id)
        case "gradient":
            let angle = try container.decode(Double.self, forKey: .angle)
            let stops = try container.decode([KairoGradientStop].self, forKey: .stops)
            self = .gradient(angle: angle, stops: stops)
        case "color":
            let color = try container.decode(KairoHexColor.self, forKey: .color)
            self = .color(color: color)
        case "image":
            let path = try container.decode(String.self, forKey: .path)
            self = .image(path: path)
        default:
            self = .defaultValue
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .wallpaper(let id):
            try container.encode("wallpaper", forKey: .type)
            try container.encode(id, forKey: .id)
        case .gradient(let angle, let stops):
            try container.encode("gradient", forKey: .type)
            try container.encode(angle, forKey: .angle)
            try container.encode(stops, forKey: .stops)
        case .color(let color):
            try container.encode("color", forKey: .type)
            try container.encode(color, forKey: .color)
        case .image(let path):
            try container.encode("image", forKey: .type)
            try container.encode(path, forKey: .path)
        }
    }
}

public struct KairoShadow: Codable, Equatable, Hashable, Sendable {
    public var intensity: Double
    public var angle: Double
    public var distance: Double
    public var blur: Double

    public static let defaultValue = KairoShadow(intensity: 0.75, angle: 90, distance: 25, blur: 20)

    public init(intensity: Double = 0.75, angle: Double = 90, distance: Double = 25, blur: Double = 20) {
        self.intensity = intensity
        self.angle = angle
        self.distance = distance
        self.blur = blur
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.intensity = try c.decodeIfPresent(Double.self, forKey: .intensity) ?? 0.75
        self.angle = try c.decodeIfPresent(Double.self, forKey: .angle) ?? 90.0
        self.distance = try c.decodeIfPresent(Double.self, forKey: .distance) ?? 25.0
        self.blur = try c.decodeIfPresent(Double.self, forKey: .blur) ?? 20.0
    }
}

public struct KairoInset: Codable, Equatable, Hashable, Sendable {
    public var padding: Double
    public var color: KairoHexColor
    public var alpha: Double

    public static let defaultValue = KairoInset(padding: 0, color: .black, alpha: 0.5)

    public init(padding: Double = 0, color: KairoHexColor = .black, alpha: Double = 0.5) {
        self.padding = padding
        self.color = color
        self.alpha = alpha
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.padding = try c.decodeIfPresent(Double.self, forKey: .padding) ?? 0.0
        self.color = try c.decodeIfPresent(KairoHexColor.self, forKey: .color) ?? .black
        self.alpha = try c.decodeIfPresent(Double.self, forKey: .alpha) ?? 0.5
    }
}

public enum KairoAspect: Codable, Equatable, Hashable, Sendable {
    case auto
    case ratio(w: UInt32, h: UInt32)

    public struct Preset: Equatable, Hashable, Sendable, Identifiable {
        public let id: String
        public let label: String
        public let shortLabel: String
        public let aspect: KairoAspect
    }

    public static let presets: [Preset] = [
        Preset(id: "auto", label: "Auto", shortLabel: "Auto", aspect: .auto),
        Preset(id: "16:9", label: "Wide 16:9", shortLabel: "16:9", aspect: .ratio(w: 16, h: 9)),
        Preset(id: "1:1", label: "Square 1:1", shortLabel: "1:1", aspect: .ratio(w: 1, h: 1)),
        Preset(id: "4:3", label: "Classic 4:3", shortLabel: "4:3", aspect: .ratio(w: 4, h: 3)),
        Preset(id: "9:16", label: "Vertical 9:16", shortLabel: "9:16", aspect: .ratio(w: 9, h: 16)),
        Preset(id: "3:4", label: "Tall 3:4", shortLabel: "3:4", aspect: .ratio(w: 3, h: 4)),
        Preset(id: "4:5", label: "Portrait 4:5", shortLabel: "4:5", aspect: .ratio(w: 4, h: 5)),
    ]

    public var numericRatio: Double? {
        switch self {
        case .auto: return nil
        case .ratio(let w, let h) where h > 0: return Double(w) / Double(h)
        case .ratio: return nil
        }
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case w
        case h
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let type = try c.decode(String.self, forKey: .type)
        switch type {
        case "ratio":
            let w = try c.decode(UInt32.self, forKey: .w)
            let h = try c.decode(UInt32.self, forKey: .h)
            self = .ratio(w: w, h: h)
        default:
            self = .auto
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .auto:
            try c.encode("auto", forKey: .type)
        case .ratio(let w, let h):
            try c.encode("ratio", forKey: .type)
            try c.encode(w, forKey: .w)
            try c.encode(h, forKey: .h)
        }
    }
}

public enum KairoClickEffect: Codable, Equatable, Hashable, Sendable {
    case none
    case circle
    case ripple(strength: Double)

    public enum Kind: String, CaseIterable, Hashable, Sendable {
        case none
        case circle
        case ripple

        public var label: String {
            switch self {
            case .none: return "None"
            case .circle: return "Circle"
            case .ripple: return "Ripple"
            }
        }
    }

    public var kind: Kind {
        switch self {
        case .none: return .none
        case .circle: return .circle
        case .ripple: return .ripple
        }
    }

    private enum CodingKeys: String, CodingKey {
        case type
        case strength
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let type = try c.decode(String.self, forKey: .type)
        switch type {
        case "circle":
            self = .circle
        case "ripple":
            let strength = try c.decodeIfPresent(Double.self, forKey: .strength) ?? 1.0
            self = .ripple(strength: strength)
        default:
            self = .none
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .none:
            try c.encode("none", forKey: .type)
        case .circle:
            try c.encode("circle", forKey: .type)
        case .ripple(let strength):
            try c.encode("ripple", forKey: .type)
            try c.encode(strength, forKey: .strength)
        }
    }
}

public enum KairoCursorSkin: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case system
    case vector
    case touch

    public var label: String {
        switch self {
        case .system: return "System"
        case .vector: return "Vector"
        case .touch: return "Touch"
        }
    }
}

/// Damped spring configuration matching Rust's `SpringConfig`.
public struct KairoSpringConfig: Codable, Equatable, Hashable, Sendable {
    public var stiffness: Double
    public var damping: Double
    public var mass: Double

    public static let screenFocused = KairoSpringConfig(stiffness: 200, damping: 40, mass: 2.25)
    public static let screenSmooth = KairoSpringConfig(stiffness: 170, damping: 50, mass: 3.0)
    public static let cursorSmooth = KairoSpringConfig(stiffness: 470, damping: 70, mass: 3.0)
    public static let cursorMedium = KairoSpringConfig(stiffness: 340, damping: 60, mass: 3.0)
    public static let cursorRapid = KairoSpringConfig(stiffness: 530, damping: 40, mass: 1.0)
    public static let instant = KairoSpringConfig(stiffness: 1, damping: 1, mass: 0)

    public init(stiffness: Double, damping: Double, mass: Double) {
        self.stiffness = stiffness
        self.damping = damping
        self.mass = mass
    }

    public var isInstant: Bool { mass <= 0 }

    /// Samples a unit-step response `0 -> 1` using the same 1 ms semi-implicit Euler
    /// integration as Rust's `NumberSpring`, for visual spring curve previews.
    public func sampleStepResponse(samples: Int = 60, durationMs: Double = 900) -> [Double] {
        guard samples > 1 else { return [1.0] }
        if isInstant {
            return Array(repeating: 1.0, count: samples)
        }
        var value = 0.0
        var velocity = 0.0
        let target = 1.0
        let dt = 0.001
        let totalSteps = max(1, Int(durationMs.rounded()))
        var out: [Double] = []
        out.reserveCapacity(samples)

        var currentStep = 0
        for idx in 0..<samples {
            let desiredStep = Int((Double(idx) / Double(samples - 1) * Double(totalSteps)).rounded())
            while currentStep < desiredStep {
                let accel = (-stiffness * (value - target) - damping * velocity) / max(mass, 0.01)
                velocity += accel * dt
                value += velocity * dt
                currentStep += 1
            }
            out.append(value)
        }
        return out
    }
}

public struct KairoCursorStyle: Codable, Equatable, Hashable, Sendable {
    public var size: Double
    public var hide: Bool
    public var skin: KairoCursorSkin
    public var smoothing: KairoSpringConfig?
    public var tilt: Double
    public var baseRotation: Double
    public var hideIdleMs: Double?
    public var loopMs: Double?
    public var freezeMs: Double
    public var clickSnapMs: Double
    public var clickEffect: KairoClickEffect

    public static let defaultValue = KairoCursorStyle()

    enum CodingKeys: String, CodingKey {
        case size
        case hide
        case skin
        case smoothing
        case tilt
        case baseRotation = "base_rotation"
        case hideIdleMs = "hide_idle_ms"
        case loopMs = "loop_ms"
        case freezeMs = "freeze_ms"
        case clickSnapMs = "click_snap_ms"
        case clickEffect = "click_effect"
    }

    public init(
        size: Double = 1.5,
        hide: Bool = false,
        skin: KairoCursorSkin = .system,
        smoothing: KairoSpringConfig? = .cursorSmooth,
        tilt: Double = 0.5,
        baseRotation: Double = 0.0,
        hideIdleMs: Double? = nil,
        loopMs: Double? = nil,
        freezeMs: Double = 0.0,
        clickSnapMs: Double = 500.0,
        clickEffect: KairoClickEffect = .none
    ) {
        self.size = size
        self.hide = hide
        self.skin = skin
        self.smoothing = smoothing
        self.tilt = tilt
        self.baseRotation = baseRotation
        self.hideIdleMs = hideIdleMs
        self.loopMs = loopMs
        self.freezeMs = freezeMs
        self.clickSnapMs = clickSnapMs
        self.clickEffect = clickEffect
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.size = try c.decodeIfPresent(Double.self, forKey: .size) ?? 1.5
        self.hide = try c.decodeIfPresent(Bool.self, forKey: .hide) ?? false
        self.skin = try c.decodeIfPresent(KairoCursorSkin.self, forKey: .skin) ?? .system
        self.smoothing = try c.decodeIfPresent(KairoSpringConfig.self, forKey: .smoothing)
        self.tilt = try c.decodeIfPresent(Double.self, forKey: .tilt) ?? 0.5
        self.baseRotation = try c.decodeIfPresent(Double.self, forKey: .baseRotation) ?? 0.0
        self.hideIdleMs = try c.decodeIfPresent(Double.self, forKey: .hideIdleMs)
        self.loopMs = try c.decodeIfPresent(Double.self, forKey: .loopMs)
        self.freezeMs = try c.decodeIfPresent(Double.self, forKey: .freezeMs) ?? 0.0
        self.clickSnapMs = try c.decodeIfPresent(Double.self, forKey: .clickSnapMs) ?? 500.0
        self.clickEffect = try c.decodeIfPresent(KairoClickEffect.self, forKey: .clickEffect) ?? .none
    }
}

public struct KairoMotionBlur: Codable, Equatable, Hashable, Sendable {
    public var amount: Double
    public var cursor: Double
    public var screenMove: Double
    public var screenZoom: Double

    public static let defaultValue = KairoMotionBlur()

    enum CodingKeys: String, CodingKey {
        case amount
        case cursor
        case screenMove = "screen_move"
        case screenZoom = "screen_zoom"
    }

    public init(amount: Double = 1.0, cursor: Double = 1.0, screenMove: Double = 1.0, screenZoom: Double = 1.0) {
        self.amount = amount
        self.cursor = cursor
        self.screenMove = screenMove
        self.screenZoom = screenZoom
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.amount = try c.decodeIfPresent(Double.self, forKey: .amount) ?? 1.0
        self.cursor = try c.decodeIfPresent(Double.self, forKey: .cursor) ?? 1.0
        self.screenMove = try c.decodeIfPresent(Double.self, forKey: .screenMove) ?? 1.0
        self.screenZoom = try c.decodeIfPresent(Double.self, forKey: .screenZoom) ?? 1.0
    }
}

public enum KairoCameraAspect: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case original
    case square
    case vertical
    case horizontal

    public var label: String {
        switch self {
        case .original: return "Original"
        case .square: return "Square"
        case .vertical: return "Vertical"
        case .horizontal: return "Wide"
        }
    }
}

public enum KairoCameraShape: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case circle
    case rounded
    case square
    case pill
    case squircle

    public var label: String {
        switch self {
        case .circle: return "Circle"
        case .rounded: return "Rounded"
        case .square: return "Square"
        case .pill: return "Pill"
        case .squircle: return "Squircle"
        }
    }

    public var isSquare: Bool {
        switch self {
        case .circle, .square, .squircle: return true
        case .rounded, .pill: return false
        }
    }

    public var usesRoundness: Bool {
        switch self {
        case .rounded, .square, .squircle: return true
        case .circle, .pill: return false
        }
    }
}

public struct KairoCameraStyle: Codable, Equatable, Hashable, Sendable {
    public var hide: Bool
    public var mirror: Bool
    public var shape: KairoCameraShape
    public var border: Double
    public var borderColor: KairoHexColor
    public var shadow: Bool
    public var size: Double
    public var roundness: Double
    public var position: KairoVec2
    public var aspect: KairoCameraAspect
    public var zoomScale: Double

    public static let defaultValue = KairoCameraStyle()

    enum CodingKeys: String, CodingKey {
        case hide
        case mirror
        case shape
        case border
        case borderColor = "border_color"
        case shadow
        case size
        case roundness
        case position
        case aspect
        case zoomScale = "zoom_scale"
    }

    public init(
        hide: Bool = false,
        mirror: Bool = false,
        shape: KairoCameraShape = .rounded,
        border: Double = 0.0,
        borderColor: KairoHexColor = .white,
        shadow: Bool = true,
        size: Double = 0.35,
        roundness: Double = 0.25,
        position: KairoVec2 = KairoVec2(x: 1.0, y: 1.0),
        aspect: KairoCameraAspect = .original,
        zoomScale: Double = 0.7
    ) {
        self.hide = hide
        self.mirror = mirror
        self.shape = shape
        self.border = border
        self.borderColor = borderColor
        self.shadow = shadow
        self.size = size
        self.roundness = roundness
        self.position = position
        self.aspect = aspect
        self.zoomScale = zoomScale
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.hide = try c.decodeIfPresent(Bool.self, forKey: .hide) ?? false
        self.mirror = try c.decodeIfPresent(Bool.self, forKey: .mirror) ?? false
        self.shape = try c.decodeIfPresent(KairoCameraShape.self, forKey: .shape) ?? .rounded
        self.border = try c.decodeIfPresent(Double.self, forKey: .border) ?? 0.0
        self.borderColor = try c.decodeIfPresent(KairoHexColor.self, forKey: .borderColor) ?? .white
        self.shadow = try c.decodeIfPresent(Bool.self, forKey: .shadow) ?? true
        self.size = try c.decodeIfPresent(Double.self, forKey: .size) ?? 0.35
        self.roundness = try c.decodeIfPresent(Double.self, forKey: .roundness) ?? 0.25
        self.position = try c.decodeIfPresent(KairoVec2.self, forKey: .position) ?? KairoVec2(x: 1.0, y: 1.0)
        self.aspect = try c.decodeIfPresent(KairoCameraAspect.self, forKey: .aspect) ?? .original
        self.zoomScale = try c.decodeIfPresent(Double.self, forKey: .zoomScale) ?? 0.7
    }
}

public struct KairoShortcutStyle: Codable, Equatable, Hashable, Sendable {
    public var show: Bool
    public var singleKeys: Bool
    public var size: Double

    public static let defaultValue = KairoShortcutStyle()

    enum CodingKeys: String, CodingKey {
        case show
        case singleKeys = "single_keys"
        case size
    }

    public init(show: Bool = false, singleKeys: Bool = false, size: Double = 1.0) {
        self.show = show
        self.singleKeys = singleKeys
        self.size = size
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.show = try c.decodeIfPresent(Bool.self, forKey: .show) ?? false
        self.singleKeys = try c.decodeIfPresent(Bool.self, forKey: .singleKeys) ?? false
        self.size = try c.decodeIfPresent(Double.self, forKey: .size) ?? 1.0
    }
}

public struct KairoCaptionStyle: Codable, Equatable, Hashable, Sendable {
    public var show: Bool
    public var size: Double

    public static let defaultValue = KairoCaptionStyle()

    public init(show: Bool = true, size: Double = 1.0) {
        self.show = show
        self.size = size
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.show = try c.decodeIfPresent(Bool.self, forKey: .show) ?? true
        self.size = try c.decodeIfPresent(Double.self, forKey: .size) ?? 1.0
    }
}

public struct KairoAudioStyle: Codable, Equatable, Hashable, Sendable {
    public var volume: Double
    public var muteMic: Bool
    public var muteSystem: Bool
    public var enhanceMic: Bool
    public var music: String?
    public var musicVolume: Double
    public var clickSounds: Bool
    public var clickVolume: Double
    public var duckUnderVoiceover: Bool
    public var duckLevel: Double

    public static let defaultValue = KairoAudioStyle()

    enum CodingKeys: String, CodingKey {
        case volume
        case muteMic = "mute_mic"
        case muteSystem = "mute_system"
        case enhanceMic = "enhance_mic"
        case music
        case musicVolume = "music_volume"
        case clickSounds = "click_sounds"
        case clickVolume = "click_volume"
        case duckUnderVoiceover = "duck_under_voiceover"
        case duckLevel = "duck_level"
    }

    public init(
        volume: Double = 1.0,
        muteMic: Bool = false,
        muteSystem: Bool = false,
        enhanceMic: Bool = true,
        music: String? = nil,
        musicVolume: Double = 0.05,
        clickSounds: Bool = false,
        clickVolume: Double = 0.25,
        duckUnderVoiceover: Bool = true,
        duckLevel: Double = 0.15
    ) {
        self.volume = volume
        self.muteMic = muteMic
        self.muteSystem = muteSystem
        self.enhanceMic = enhanceMic
        self.music = music
        self.musicVolume = musicVolume
        self.clickSounds = clickSounds
        self.clickVolume = clickVolume
        self.duckUnderVoiceover = duckUnderVoiceover
        self.duckLevel = duckLevel
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.volume = try c.decodeIfPresent(Double.self, forKey: .volume) ?? 1.0
        self.muteMic = try c.decodeIfPresent(Bool.self, forKey: .muteMic) ?? false
        self.muteSystem = try c.decodeIfPresent(Bool.self, forKey: .muteSystem) ?? false
        self.enhanceMic = try c.decodeIfPresent(Bool.self, forKey: .enhanceMic) ?? true
        self.music = try c.decodeIfPresent(String.self, forKey: .music)
        self.musicVolume = try c.decodeIfPresent(Double.self, forKey: .musicVolume) ?? 0.05
        self.clickSounds = try c.decodeIfPresent(Bool.self, forKey: .clickSounds) ?? false
        self.clickVolume = try c.decodeIfPresent(Double.self, forKey: .clickVolume) ?? 0.25
        self.duckUnderVoiceover = try c.decodeIfPresent(Bool.self, forKey: .duckUnderVoiceover) ?? true
        self.duckLevel = try c.decodeIfPresent(Double.self, forKey: .duckLevel) ?? 0.15
    }
}

public enum KairoDeviceFrame: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case none
    case laptop
    case phone
    case tablet

    public var label: String {
        switch self {
        case .none: return "None"
        case .laptop: return "Laptop"
        case .phone: return "Phone"
        case .tablet: return "Tablet"
        }
    }
}

public struct KairoStyle: Codable, Equatable, Hashable, Sendable {
    public var background: KairoBackground
    public var backgroundBlur: Double
    public var padding: Double
    public var cornerRadius: Double
    public var shadow: KairoShadow
    public var inset: KairoInset
    public var aspect: KairoAspect
    public var crop: KairoRect
    public var cursor: KairoCursorStyle
    public var screenSpring: KairoSpringConfig
    public var motionBlur: KairoMotionBlur
    public var camera: KairoCameraStyle
    public var shortcuts: KairoShortcutStyle
    public var captions: KairoCaptionStyle
    public var audio: KairoAudioStyle
    public var defaultZoom: Double
    public var device: KairoDeviceFrame

    public static let defaultValue = KairoStyle()

    enum CodingKeys: String, CodingKey {
        case background
        case backgroundBlur = "background_blur"
        case padding
        case cornerRadius = "corner_radius"
        case shadow
        case inset
        case aspect
        case crop
        case cursor
        case screenSpring = "screen_spring"
        case motionBlur = "motion_blur"
        case camera
        case shortcuts
        case captions
        case audio
        case defaultZoom = "default_zoom"
        case device
    }

    public init(
        background: KairoBackground = .defaultValue,
        backgroundBlur: Double = 0.0,
        padding: Double = 10.0,
        cornerRadius: Double = 12.0,
        shadow: KairoShadow = .defaultValue,
        inset: KairoInset = .defaultValue,
        aspect: KairoAspect = .auto,
        crop: KairoRect = .unit,
        cursor: KairoCursorStyle = .defaultValue,
        screenSpring: KairoSpringConfig = .screenFocused,
        motionBlur: KairoMotionBlur = .defaultValue,
        camera: KairoCameraStyle = .defaultValue,
        shortcuts: KairoShortcutStyle = .defaultValue,
        captions: KairoCaptionStyle = .defaultValue,
        audio: KairoAudioStyle = .defaultValue,
        defaultZoom: Double = 2.0,
        device: KairoDeviceFrame = .none
    ) {
        self.background = background
        self.backgroundBlur = backgroundBlur
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.shadow = shadow
        self.inset = inset
        self.aspect = aspect
        self.crop = crop
        self.cursor = cursor
        self.screenSpring = screenSpring
        self.motionBlur = motionBlur
        self.camera = camera
        self.shortcuts = shortcuts
        self.captions = captions
        self.audio = audio
        self.defaultZoom = defaultZoom
        self.device = device
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.background = try c.decodeIfPresent(KairoBackground.self, forKey: .background) ?? .defaultValue
        self.backgroundBlur = try c.decodeIfPresent(Double.self, forKey: .backgroundBlur) ?? 0.0
        self.padding = try c.decodeIfPresent(Double.self, forKey: .padding) ?? 10.0
        self.cornerRadius = try c.decodeIfPresent(Double.self, forKey: .cornerRadius) ?? 12.0
        self.shadow = try c.decodeIfPresent(KairoShadow.self, forKey: .shadow) ?? .defaultValue
        self.inset = try c.decodeIfPresent(KairoInset.self, forKey: .inset) ?? .defaultValue
        self.aspect = try c.decodeIfPresent(KairoAspect.self, forKey: .aspect) ?? .auto
        self.crop = try c.decodeIfPresent(KairoRect.self, forKey: .crop) ?? .unit
        self.cursor = try c.decodeIfPresent(KairoCursorStyle.self, forKey: .cursor) ?? .defaultValue
        self.screenSpring = try c.decodeIfPresent(KairoSpringConfig.self, forKey: .screenSpring) ?? .screenFocused
        self.motionBlur = try c.decodeIfPresent(KairoMotionBlur.self, forKey: .motionBlur) ?? .defaultValue
        self.camera = try c.decodeIfPresent(KairoCameraStyle.self, forKey: .camera) ?? .defaultValue
        self.shortcuts = try c.decodeIfPresent(KairoShortcutStyle.self, forKey: .shortcuts) ?? .defaultValue
        self.captions = try c.decodeIfPresent(KairoCaptionStyle.self, forKey: .captions) ?? .defaultValue
        self.audio = try c.decodeIfPresent(KairoAudioStyle.self, forKey: .audio) ?? .defaultValue
        self.defaultZoom = try c.decodeIfPresent(Double.self, forKey: .defaultZoom) ?? 2.0
        self.device = try c.decodeIfPresent(KairoDeviceFrame.self, forKey: .device) ?? .none
    }
}
