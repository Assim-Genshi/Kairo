import Foundation
import KairoDesignSystem

/// Declarative single source of truth for all App, Window, Library, Editor, Timeline,
/// Playback, and Sidebar Inspector commands (excluding the isolated Recording Toolbar catalog).
public enum KairoCommandCatalog {
    public static let all: [KairoCommand] = [
        // MARK: - Window & App
        KairoCommand(
            id: .appToggleToolbar,
            title: "Show Toolbar",
            alternateTitle: "Hide Toolbar",
            subtitle: "Toggle the floating recording toolbar",
            icon: .panelBottomOpen,
            alternateIcon: .panelBottomClose,
            shortcutName: .appToggleToolbar,
            category: .app,
            scope: .global,
            keywords: ["toolbar", "recorder", "panel", "show", "hide"],
            action: .app(.toggleToolbar)
        ),
        KairoCommand(
            id: .windowOpenLibrary,
            title: "Open Library",
            menuTitle: "Open Library…",
            subtitle: "Open Project Library",
            icon: .folderOpen,
            shortcutName: .windowOpenLibrary,
            category: .window,
            scope: .global,
            keywords: ["projects", "recordings", "library", "browse"],
            action: .window(.openLibrary)
        ),
        KairoCommand(
            id: .windowOpenRecording,
            title: "Open…",
            menuTitle: "Open Recording…",
            subtitle: "Open Recording from Disk",
            icon: .folderOpen,
            shortcutName: .windowOpenRecording,
            category: .window,
            scope: .global,
            keywords: ["open", "file", "import", "kairo", "disk"],
            action: .window(.openRecording)
        ),
        KairoCommand(
            id: .windowOpenSettings,
            title: "Open Settings",
            menuTitle: "Settings…",
            subtitle: "Manage general, appearance and shortcuts",
            icon: .settings,
            shortcutName: .windowOpenSettings,
            category: .window,
            scope: .global,
            keywords: ["preferences", "options", "config", "settings", "theme", "shortcuts"],
            action: .window(.openSettings)
        ),
        KairoCommand(
            id: .windowOpenAbout,
            title: "About Kairo",
            menuTitle: "About Kairo",
            subtitle: "Version, build, license, and credits",
            icon: .info,
            category: .window,
            scope: .global,
            keywords: ["about", "version", "build", "license", "credits", "info"],
            action: .window(.openAbout)
        ),
        KairoCommand(
            id: .appCheckForUpdates,
            title: "Check for Updates",
            menuTitle: "Check for Updates…",
            subtitle: "Check for newer versions of Kairo",
            icon: .download,
            category: .app,
            scope: .global,
            keywords: ["update", "updates", "upgrade", "sparkle", "version", "release"],
            action: .app(.checkForUpdates)
        ),
        KairoCommand(
            id: .appQuit,
            title: "Quit Kairo",
            subtitle: "Close all windows and quit Kairo",
            icon: .power,
            shortcutName: .appQuit,
            category: .app,
            scope: .global,
            keywords: ["exit", "close", "quit", "terminate"],
            action: .app(.quit)
        ),

        // MARK: - Library
        KairoCommand(
            id: .libraryNewRecording,
            title: "New Recording",
            subtitle: "Start New Recording",
            icon: .record,
            category: .library,
            scope: .library,
            keywords: ["record", "capture", "screen", "new"],
            action: .library(.newRecording)
        ),

        // MARK: - Editor
        KairoCommand(
            id: .editorCommandBar,
            title: "Command Bar",
            subtitle: "Search and run commands",
            icon: .search,
            shortcutName: .editorCommandBar,
            category: .editor,
            scope: .editor,
            keywords: ["command", "palette", "search", "actions", "shortcuts"],
            action: .editor(.toggleCommandBar)
        ),
        KairoCommand(
            id: .editorUndo,
            title: "Undo",
            subtitle: "Undo",
            icon: .undo2,
            shortcutName: .editorUndo,
            category: .editor,
            scope: .editor,
            keywords: ["undo", "revert", "history"],
            action: .editor(.undo)
        ),
        KairoCommand(
            id: .editorRedo,
            title: "Redo",
            subtitle: "Redo",
            icon: .redo2,
            shortcutName: .editorRedo,
            category: .editor,
            scope: .editor,
            keywords: ["redo", "restore", "history"],
            action: .editor(.redo)
        ),
        KairoCommand(
            id: .editorSave,
            title: "Save",
            subtitle: "Save project",
            icon: .save,
            shortcutName: .editorSave,
            category: .editor,
            scope: .editor,
            keywords: ["save", "write", "project"],
            action: .editor(.save)
        ),
        KairoCommand(
            id: .editorExport,
            title: "Export",
            subtitle: "Export video or GIF",
            icon: .download,
            shortcutName: .editorExport,
            category: .editor,
            scope: .editor,
            keywords: ["export", "render", "mp4", "gif", "share"],
            action: .editor(.export)
        ),
        KairoCommand(
            id: .editorClearSelectionOrCrop,
            title: "Clear Selection",
            subtitle: "Exit crop mode or clear selection",
            icon: .x,
            shortcutName: .editorClearSelectionOrCrop,
            category: .editor,
            scope: .editor,
            keywords: ["deselect", "cancel", "escape", "crop"],
            action: .editor(.clearSelectionOrCrop)
        ),

        // MARK: - Timeline
        KairoCommand(
            id: .timelineSplitAtPlayhead,
            title: "Split",
            subtitle: "Split clip at playhead",
            icon: .scissors,
            shortcutName: .timelineSplitAtPlayhead,
            category: .timeline,
            scope: .editor,
            keywords: ["split", "cut", "slice", "trim"],
            action: .timeline(.splitAtPlayhead)
        ),
        KairoCommand(
            id: .timelineAddZoom,
            title: "Zoom",
            subtitle: "Add zoom at playhead",
            icon: .zoomIn,
            shortcutName: .timelineAddZoom,
            category: .timeline,
            scope: .editor,
            keywords: ["zoom", "focus", "magnify", "keyframe"],
            action: .timeline(.addZoom)
        ),
        KairoCommand(
            id: .timelineAddMask,
            title: "Mask",
            subtitle: "Add privacy mask at playhead",
            icon: .eyeOff,
            shortcutName: .timelineAddMask,
            category: .timeline,
            scope: .editor,
            keywords: ["mask", "blur", "redact", "privacy", "hide"],
            action: .timeline(.addMask)
        ),
        KairoCommand(
            id: .timelineAddLayout,
            title: "Layout",
            subtitle: "Add camera layout override",
            icon: .layoutPanelLeft,
            shortcutName: .timelineAddLayout,
            category: .timeline,
            scope: .editor,
            keywords: ["layout", "camera", "pip", "override"],
            action: .timeline(.addLayout)
        ),
        KairoCommand(
            id: .timelineDeleteSelection,
            title: "Delete Selection",
            subtitle: "Delete selected item",
            icon: .trash,
            shortcutName: .timelineDeleteSelection,
            category: .timeline,
            scope: .editor,
            keywords: ["delete", "remove", "trash", "clear"],
            action: .timeline(.deleteSelection)
        ),
        KairoCommand(
            id: .timelineZoomOut,
            title: "Zoom Out Timeline",
            subtitle: "Zoom out timeline",
            icon: .zoomOut,
            shortcutName: .timelineZoomOut,
            category: .timeline,
            scope: .editor,
            keywords: ["timeline", "zoom out", "shrink"],
            action: .timeline(.zoomOut)
        ),
        KairoCommand(
            id: .timelineZoomIn,
            title: "Zoom In Timeline",
            subtitle: "Zoom in timeline",
            icon: .zoomIn,
            shortcutName: .timelineZoomIn,
            category: .timeline,
            scope: .editor,
            keywords: ["timeline", "zoom in", "expand"],
            action: .timeline(.zoomIn)
        ),

        // MARK: - Playback
        KairoCommand(
            id: .playbackPreviousFrame,
            title: "Previous Frame",
            subtitle: "Previous frame",
            icon: .chevronLeft,
            shortcutName: .playbackPreviousFrame,
            category: .playback,
            scope: .editor,
            keywords: ["step", "back", "frame", "rewind"],
            action: .playback(.previousFrame)
        ),
        KairoCommand(
            id: .playbackTogglePlay,
            title: "Play",
            alternateTitle: "Pause",
            subtitle: "Play / Pause",
            icon: .play,
            alternateIcon: .pause,
            shortcutName: .playbackTogglePlay,
            category: .playback,
            scope: .editor,
            keywords: ["play", "pause", "transport", "preview"],
            action: .playback(.togglePlay)
        ),
        KairoCommand(
            id: .playbackNextFrame,
            title: "Next Frame",
            subtitle: "Next frame",
            icon: .chevronRight,
            shortcutName: .playbackNextFrame,
            category: .playback,
            scope: .editor,
            keywords: ["step", "forward", "frame", "advance"],
            action: .playback(.nextFrame)
        ),
        KairoCommand(
            id: .playbackToggleLoop,
            title: "Loop Playback",
            subtitle: "Loop playback",
            icon: .repeat,
            shortcutName: .playbackToggleLoop,
            category: .playback,
            scope: .editor,
            keywords: ["loop", "repeat", "playback"],
            action: .playback(.toggleLoop)
        ),

        // MARK: - Inspector Tabs
        KairoCommand(
            id: .inspectorCanvas,
            title: "Canvas",
            subtitle: "Adjust background, padding, and frame",
            icon: .image,
            category: .inspector,
            scope: .editor,
            keywords: ["canvas", "background", "wallpaper", "padding", "aspect"],
            action: .inspector(.canvas)
        ),
        KairoCommand(
            id: .inspectorCursor,
            title: "Cursor",
            subtitle: "Customize cursor style and smoothing",
            icon: .cursor,
            category: .inspector,
            scope: .editor,
            keywords: ["cursor", "pointer", "click", "smoothing"],
            action: .inspector(.cursor)
        ),
        KairoCommand(
            id: .inspectorCamera,
            title: "Camera",
            subtitle: "Configure camera bubble and framing",
            icon: .camera,
            category: .inspector,
            scope: .editor,
            keywords: ["camera", "webcam", "pip", "bubble"],
            action: .inspector(.camera)
        ),
        KairoCommand(
            id: .inspectorCaptions,
            title: "Captions",
            subtitle: "Generate and style video captions",
            icon: .closedCaption,
            category: .inspector,
            scope: .editor,
            keywords: ["captions", "subtitles", "transcript"],
            action: .inspector(.captions)
        ),
        KairoCommand(
            id: .inspectorAudio,
            title: "Audio",
            subtitle: "Balance microphone, system audio, and music",
            icon: .music,
            category: .inspector,
            scope: .editor,
            keywords: ["audio", "sound", "volume", "music", "mic"],
            action: .inspector(.audio)
        ),
        KairoCommand(
            id: .inspectorShortcuts,
            title: "Keys",
            subtitle: "Style on-screen keyboard shortcut badges",
            icon: .keyboard,
            category: .inspector,
            scope: .editor,
            keywords: ["keys", "shortcuts", "keystrokes", "badges"],
            action: .inspector(.shortcuts)
        ),
        KairoCommand(
            id: .inspectorMotion,
            title: "Motion",
            subtitle: "Configure zoom and motion curves",
            icon: .chartBellCurve,
            category: .inspector,
            scope: .editor,
            keywords: ["motion", "spring", "animation", "blur"],
            action: .inspector(.motion)
        ),
    ]

    private static let byID: [KairoCommandID: KairoCommand] = {
        Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    }()

    /// Returns the single-source-of-truth command definition for `id`.
    public static func command(for id: KairoCommandID) -> KairoCommand {
        guard let command = byID[id] else {
            preconditionFailure("Missing KairoCommandCatalog entry for \(id.rawValue)")
        }
        return command
    }

    /// Returns all commands belonging to the specified scope in catalog order.
    public static func commands(inScope scope: KairoCommandScope) -> [KairoCommand] {
        all.filter { $0.scope == scope }
    }

    /// Curated default commands shown when the Editor Command Bar opens with an empty search query.
    public static let featuredEditorCommandIDs: [KairoCommandID] = [
        .timelineAddZoom,
        .timelineSplitAtPlayhead,
        .timelineAddMask,
        .timelineAddLayout,
        .editorExport,
        .editorSave,
        .editorUndo,
        .editorRedo,
        .windowOpenSettings,
        .windowOpenLibrary,
    ]

    /// Returns the curated default commands in display order.
    public static func featuredCommands(for ids: [KairoCommandID] = featuredEditorCommandIDs) -> [KairoCommand] {
        ids.map(command(for:))
    }

    /// Returns all commands belonging to the specified category in catalog order.
    public static func commands(inCategory category: KairoCommandCategory) -> [KairoCommand] {
        all.filter { $0.category == category }
    }
}
