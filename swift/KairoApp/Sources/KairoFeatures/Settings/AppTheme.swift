import AppKit
import SwiftUI
import KairoDesignSystem

/// Selectable appearance theme presented in Kairo's settings panel.
public enum AppTheme: String, CaseIterable, Hashable, Sendable {
    case light
    case dark
    case system

    public var title: String {
        switch self {
        case .light: "Light"
        case .dark: "Dark"
        case .system: "System"
        }
    }

    public var icon: KairoIcon {
        switch self {
        case .light: .sunDim
        case .dark: .moonStar
        case .system: .sparkles
        }
    }

    public var nsAppearance: NSAppearance? {
        switch self {
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        case .system: nil
        }
    }

    public static var segmentOptions: [KairoSegmentOption<AppTheme>] {
        allCases.map { theme in
            KairoSegmentOption(
                value: theme,
                icon: theme.icon,
                accessibilityLabel: theme.title
            )
        }
    }
}
