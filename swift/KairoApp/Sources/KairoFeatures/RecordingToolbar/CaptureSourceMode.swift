import Foundation
import KairoDesignSystem

/// Capture mode selectable in the bottom recording toolbar's segmented tabs.
public enum CaptureSourceMode: String, CaseIterable, Hashable, Codable, Sendable {
    case fullScreen
    case window
    case area

    public var title: String {
        switch self {
        case .fullScreen: "Full Screen"
        case .window: "Window"
        case .area: "Area"
        }
    }

    public var icon: KairoIcon {
        switch self {
        case .fullScreen: .fullscreen
        case .window: .appWindowMac
        case .area: .crop
        }
    }

    public static var segmentOptions: [KairoSegmentOption<CaptureSourceMode>] {
        allCases.map { mode in
            KairoSegmentOption(value: mode, icon: mode.icon, accessibilityLabel: mode.title)
        }
    }
}
