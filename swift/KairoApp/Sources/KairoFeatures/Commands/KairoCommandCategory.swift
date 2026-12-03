import Foundation

/// Logical groupings for commands in the Command Bar and Shortcut Settings.
public enum KairoCommandCategory: String, CaseIterable, Hashable, Codable, Sendable {
    case window
    case app
    case library
    case editor
    case timeline
    case playback
    case inspector

    public var title: String {
        switch self {
        case .window: "Window"
        case .app: "App"
        case .library: "Library"
        case .editor: "Editor"
        case .timeline: "Timeline"
        case .playback: "Playback"
        case .inspector: "Inspector"
        }
    }
}
