import Foundation
import KairoDesignSystem

/// Primary style inspector tabs arranged vertically on the left rail of the Editor sidebar.
public enum EditorSidebarTab: String, CaseIterable, Hashable, Identifiable, Sendable {
    case canvas
    case cursor
    case camera
    case captions
    case audio
    case shortcuts
    case motion

    public var id: String { rawValue }

    public var commandID: KairoCommandID {
        switch self {
        case .canvas: .inspectorCanvas
        case .cursor: .inspectorCursor
        case .camera: .inspectorCamera
        case .captions: .inspectorCaptions
        case .audio: .inspectorAudio
        case .shortcuts: .inspectorShortcuts
        case .motion: .inspectorMotion
        }
    }

    public var command: KairoCommand {
        KairoCommandCatalog.command(for: commandID)
    }

    public var title: String {
        command.title
    }

    public var icon: KairoIcon {
        command.icon
    }
}
