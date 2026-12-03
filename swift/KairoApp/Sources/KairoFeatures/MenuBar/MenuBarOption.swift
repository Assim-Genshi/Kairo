import Foundation
import KairoDesignSystem
import KeyboardShortcuts

/// Configuration and option definitions for Kairo's macOS menu bar extra,
/// backed by `KairoCommandCatalog` and `KairoShortcuts`.
public enum MenuBarOption: Hashable, Sendable {
    case toggleToolbar
    case openLibrary
    case openRecording
    case recentRecordings
    case settings
    case quit

    public static let statusTitle = "Kairo"
    public static let statusIcon: KairoIcon = .video

    public var commandID: KairoCommandID? {
        switch self {
        case .toggleToolbar: .appToggleToolbar
        case .openLibrary: .windowOpenLibrary
        case .openRecording: .windowOpenRecording
        case .recentRecordings: nil
        case .settings: .windowOpenSettings
        case .quit: .appQuit
        }
    }

    public var command: KairoCommand? {
        commandID.map(KairoCommandCatalog.command(for:))
    }

    public var shortcutName: KeyboardShortcuts.Name? {
        command?.shortcutName
    }

    public func title(isToolbarVisible: Bool) -> String {
        guard let command else {
            return "Recent Recordings"
        }
        return command.resolvedMenuTitle(isActive: isToolbarVisible)
    }

    @MainActor
    public var keyEquivalent: String {
        shortcutName?.shortcut?.nsMenuItemKeyEquivalent ?? ""
    }
}
