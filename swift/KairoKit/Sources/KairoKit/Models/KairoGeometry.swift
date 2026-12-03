import AppKit
import Foundation
import KairoCoreBindings
import SwiftUI

/// 2D point matching Rust's `kairo_engine::engine::geom::Vec2`.
public struct KairoVec2: Codable, Equatable, Hashable, Sendable {
    public var x: Double
    public var y: Double

    public static let zero = KairoVec2(x: 0, y: 0)
    public static let center = KairoVec2(x: 0.5, y: 0.5)

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public init(dto: Point2D) {
        self.x = dto.x
        self.y = dto.y
    }

    public var asPoint2D: Point2D {
        Point2D(x: x, y: y)
    }
}

/// 2D rectangle matching Rust's `kairo_engine::engine::geom::Rect` (`{ x, y, w, h }`).
public struct KairoRect: Codable, Equatable, Hashable, Sendable {
    public var x: Double
    public var y: Double
    public var w: Double
    public var h: Double

    public static let unit = KairoRect(x: 0, y: 0, w: 1, h: 1)

    public init(x: Double, y: Double, w: Double, h: Double) {
        self.x = x
        self.y = y
        self.w = w
        self.h = h
    }

    public init(dto: RectDto) {
        self.x = dto.x
        self.y = dto.y
        self.w = dto.width
        self.h = dto.height
    }

    public var asRectDto: RectDto {
        RectDto(x: x, y: y, width: w, height: h)
    }

    public var maxX: Double { x + w }
    public var maxY: Double { y + h }
    public var center: KairoVec2 { KairoVec2(x: x + w * 0.5, y: y + h * 0.5) }

    public var isFullUnit: Bool {
        abs(x) < 0.001 && abs(y) < 0.001 && abs(w - 1.0) < 0.001 && abs(h - 1.0) < 0.001
    }

    /// Clamps coordinates into normalized `[0, 1]` bounds with a minimum size.
    public func clampedNormalized(minSize: Double = 0.04) -> KairoRect {
        let clampedW = min(max(w, minSize), 1.0)
        let clampedH = min(max(h, minSize), 1.0)
        let clampedX = min(max(x, 0.0), 1.0 - clampedW)
        let clampedY = min(max(y, 0.0), 1.0 - clampedH)
        return KairoRect(x: clampedX, y: clampedY, w: clampedW, h: clampedH)
    }
}

/// sRGB color serialized identically to Rust's `Color` (`#rrggbb` or `#rrggbbaa`).
public struct KairoHexColor: Codable, Equatable, Hashable, Sendable {
    public var r: UInt8
    public var g: UInt8
    public var b: UInt8
    public var a: UInt8

    public static let black = KairoHexColor(r: 0, g: 0, b: 0, a: 255)
    public static let white = KairoHexColor(r: 255, g: 255, b: 255, a: 255)

    public init(r: UInt8, g: UInt8, b: UInt8, a: UInt8 = 255) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }

    public init?(hex: String) {
        let trimmed = hex.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let chars = Array(trimmed)
        func byte(at index: Int) -> UInt8? {
            guard index + 1 < chars.count else { return nil }
            return UInt8(String(chars[index...(index + 1)]), radix: 16)
        }
        switch chars.count {
        case 6:
            guard let r = byte(at: 0), let g = byte(at: 2), let b = byte(at: 4) else { return nil }
            self.init(r: r, g: g, b: b, a: 255)
        case 8:
            guard let r = byte(at: 0), let g = byte(at: 2), let b = byte(at: 4), let a = byte(at: 6) else { return nil }
            self.init(r: r, g: g, b: b, a: a)
        default:
            return nil
        }
    }

    public var hexString: String {
        if a == 255 {
            return String(format: "#%02x%02x%02x", r, g, b)
        }
        return String(format: "#%02x%02x%02x%02x", r, g, b, a)
    }

    public init(nsColor: NSColor) {
        let rgb = nsColor.usingColorSpace(.sRGB) ?? nsColor
        var rf: CGFloat = 0
        var gf: CGFloat = 0
        var bf: CGFloat = 0
        var af: CGFloat = 1
        rgb.getRed(&rf, green: &gf, blue: &bf, alpha: &af)
        self.r = UInt8(clamping: Int((rf * 255.0).rounded()))
        self.g = UInt8(clamping: Int((gf * 255.0).rounded()))
        self.b = UInt8(clamping: Int((bf * 255.0).rounded()))
        self.a = UInt8(clamping: Int((af * 255.0).rounded()))
    }

    public init(swiftUIColor: Color) {
        self.init(nsColor: NSColor(swiftUIColor))
    }

    public var nsColor: NSColor {
        NSColor(
            srgbRed: CGFloat(r) / 255.0,
            green: CGFloat(g) / 255.0,
            blue: CGFloat(b) / 255.0,
            alpha: CGFloat(a) / 255.0
        )
    }

    public var swiftUIColor: Color {
        Color(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        guard let parsed = KairoHexColor(hex: raw) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Invalid hex color: \(raw)"
            )
        }
        self = parsed
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(hexString)
    }
}
