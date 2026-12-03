import Foundation
import KairoDesignSystem

/// Configuration and option definitions for Kairo's macOS menu bar extra.
public enum MenuBarOption: Hashable, Sendable {
    case toggleToolbar
    case openLibrary
    case openRecording
    case recentRecordings
    case settings
    case quit

    public static let statusTitle = "Kairo"
    public static let statusIcon: KairoIcon = .video

    public func title(isToolbarVisible: Bool) -> String {
        switch self {
        case .toggleToolbar:
            isToolbarVisible ? "Hide Toolbar" : "Show Toolbar"
        case .openLibrary:
            "Open Library…"
        case .openRecording:
            "Open Recording…"
        case .recentRecordings:
            "Recent Recordings"
        case .settings:
            "Settings…"
        case .quit:
            "Quit Kairo"
        }
    }

    public var keyEquivalent: String {
        switch self {
        case .toggleToolbar: ""
        case .openLibrary: "l"
        case .openRecording: "o"
        case .recentRecordings: ""
        case .settings: ","
        case .quit: "q"
        }
    }
}
