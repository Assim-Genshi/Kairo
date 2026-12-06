import Foundation
import KairoDesignSystem

/// Selectable Dock icon appearance presented in Kairo's settings panel.
public enum AppIconStyle: String, CaseIterable, Hashable, Sendable {
    case auto
    case light
    case lightFlat = "light-flat"
    case dark

    public var title: String {
        switch self {
        case .auto: SettingsCopy.appIconAuto
        case .light: SettingsCopy.appIconLight
        case .lightFlat: SettingsCopy.appIconLightFlat
        case .dark: SettingsCopy.appIconDark
        }
    }

    /// Resolves the concrete `.icns` variant for a given app theme and macOS dark-mode state.
    public func resolvedVariant(for theme: AppTheme, systemIsDark: Bool) -> KairoAppIconVariant {
        switch self {
        case .auto:
            switch theme {
            case .light: .light
            case .dark: .dark
            case .system: systemIsDark ? .dark : .light
            }
        case .light:
            .light
        case .lightFlat:
            .lightFlat
        case .dark:
            .dark
        }
    }

    public static var segmentOptions: [KairoSegmentOption<AppIconStyle>] {
        allCases.map { style in
            KairoSegmentOption(
                value: style,
                title: style.title
            )
        }
    }
}
