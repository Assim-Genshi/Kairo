import Foundation

/// Stable identifiers for every command in `KairoCommandCatalog`.
public enum KairoCommandID: String, CaseIterable, Hashable, Codable, Sendable {
    // App & Window
    case appToggleToolbar = "app.toggle-toolbar"
    case windowOpenLibrary = "window.open-library"
    case windowOpenRecording = "window.open-recording"
    case windowOpenSettings = "window.open-settings"
    case windowOpenAbout = "window.open-about"
    case appCheckForUpdates = "app.check-for-updates"
    case appQuit = "app.quit"

    // Library
    case libraryNewRecording = "library.new-recording"

    // Editor
    case editorCommandBar = "editor.command-bar"
    case editorUndo = "editor.undo"
    case editorRedo = "editor.redo"
    case editorSave = "editor.save"
    case editorExport = "editor.export"
    case editorClearSelectionOrCrop = "editor.clear-selection-or-crop"

    // Timeline
    case timelineSplitAtPlayhead = "timeline.split-at-playhead"
    case timelineAddZoom = "timeline.add-zoom"
    case timelineAddMask = "timeline.add-mask"
    case timelineAddLayout = "timeline.add-layout"
    case timelineDeleteSelection = "timeline.delete-selection"
    case timelineZoomOut = "timeline.zoom-out"
    case timelineZoomIn = "timeline.zoom-in"

    // Playback
    case playbackPreviousFrame = "playback.previous-frame"
    case playbackTogglePlay = "playback.toggle-play"
    case playbackNextFrame = "playback.next-frame"
    case playbackToggleLoop = "playback.toggle-loop"

    // Inspector Tabs
    case inspectorCanvas = "inspector.canvas"
    case inspectorCursor = "inspector.cursor"
    case inspectorCamera = "inspector.camera"
    case inspectorCaptions = "inspector.captions"
    case inspectorAudio = "inspector.audio"
    case inspectorShortcuts = "inspector.shortcuts"
    case inspectorMotion = "inspector.motion"
}
