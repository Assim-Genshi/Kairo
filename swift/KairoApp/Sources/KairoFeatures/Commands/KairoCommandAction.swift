import Foundation

/// Pure typed intent emitted by a `KairoCommand` and executed by `KairoCommandDispatcher`.
public enum KairoCommandAction: Hashable, Sendable {
    public enum AppAction: Hashable, Sendable {
        case toggleToolbar
        case checkForUpdates
        case quit
    }

    public enum WindowAction: Hashable, Sendable {
        case openLibrary
        case openRecording
        case openSettings
        case openAbout
    }

    public enum LibraryAction: Hashable, Sendable {
        case newRecording
    }

    public enum EditorAction: Hashable, Sendable {
        case toggleCommandBar
        case undo
        case redo
        case save
        case export
        case clearSelectionOrCrop
    }

    public enum TimelineAction: Hashable, Sendable {
        case splitAtPlayhead
        case addZoom
        case addMask
        case addLayout
        case deleteSelection
        case zoomOut
        case zoomIn
    }

    public enum PlaybackAction: Hashable, Sendable {
        case previousFrame
        case togglePlay
        case nextFrame
        case toggleLoop
    }

    case app(AppAction)
    case window(WindowAction)
    case library(LibraryAction)
    case editor(EditorAction)
    case timeline(TimelineAction)
    case playback(PlaybackAction)
    case inspector(EditorSidebarTab)
}
