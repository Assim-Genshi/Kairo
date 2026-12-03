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

    public var title: String {
        switch self {
        case .canvas: return "Canvas"
        case .cursor: return "Cursor"
        case .camera: return "Camera"
        case .captions: return "Captions"
        case .audio: return "Audio"
        case .shortcuts: return "Keys"
        case .motion: return "Motion"
        }
    }

    public var icon: KairoIcon {
        switch self {
        case .canvas: return .image
        case .cursor: return .cursor
        case .camera: return .camera
        case .captions: return .closedCaption
        case .audio: return .music
        case .shortcuts: return .keyboard
        case .motion: return .wandSparkles
        }
    }
}
