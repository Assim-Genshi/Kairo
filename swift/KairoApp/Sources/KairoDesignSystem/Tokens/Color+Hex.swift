import AppKit
import SwiftUI

public extension Color {
    /// Creates a `Color` from a 24-bit RGB hex literal (e.g. `0xfb530b`) with optional opacity.
    init(hex: UInt32, opacity: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }

    /// Creates an adaptive macOS `Color` that resolves cleanly across light and dark appearances.
    static func adaptive(
        light lightHex: UInt32,
        lightOpacity: Double = 1.0,
        dark darkHex: UInt32,
        darkOpacity: Double = 1.0
    ) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let hex = isDark ? darkHex : lightHex
            let alpha = isDark ? darkOpacity : lightOpacity
            let red = CGFloat((hex >> 16) & 0xFF) / 255.0
            let green = CGFloat((hex >> 8) & 0xFF) / 255.0
            let blue = CGFloat(hex & 0xFF) / 255.0
            return NSColor(srgbRed: red, green: green, blue: blue, alpha: CGFloat(alpha))
        })
    }
}
