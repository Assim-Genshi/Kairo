import Foundation
import KairoDesignSystem

/// Top-level navigation sections displayed in Kairo's Settings sidebar.
public enum SettingsTab: String, CaseIterable, Hashable, Identifiable, Sendable {
    case general
    case appearance
    case about

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .general: SettingsCopy.tabGeneral
        case .appearance: SettingsCopy.tabAppearance
        case .about: SettingsCopy.tabAbout
        }
    }

    public var icon: KairoIcon {
        switch self {
        case .general: .settings
        case .appearance: .appearance
        case .about: .info
        }
    }

    public static let segmentOptions: [KairoSegmentOption<SettingsTab>] = allCases.map { tab in
        KairoSegmentOption(value: tab, title: tab.title, icon: tab.icon)
    }
}
