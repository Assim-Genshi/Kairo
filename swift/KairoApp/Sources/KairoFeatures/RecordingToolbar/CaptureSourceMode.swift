import Foundation
import KairoDesignSystem

/// Capture mode selectable in the bottom recording toolbar's segmented tabs.
public enum CaptureSourceMode: String, CaseIterable, Hashable, Codable, Sendable {
    case fullScreen
    case window
    case area

    public var commandID: RecordingToolbarCommandID {
        switch self {
        case .fullScreen: .modeFullScreen
        case .window: .modeWindow
        case .area: .modeArea
        }
    }

    public var command: RecordingToolbarCommand {
        RecordingToolbarCatalog.command(for: commandID)
    }

    public var title: String {
        command.title
    }

    public var icon: KairoIcon {
        command.icon
    }

    public static var segmentOptions: [KairoSegmentOption<CaptureSourceMode>] {
        allCases.map { mode in
            KairoSegmentOption(value: mode, icon: mode.icon, accessibilityLabel: mode.title)
        }
    }
}
