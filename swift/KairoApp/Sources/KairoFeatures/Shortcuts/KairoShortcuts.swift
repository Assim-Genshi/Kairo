import AppKit
import Foundation
import KairoDesignSystem
@_exported import KeyboardShortcuts

/// Single source of truth for all Kairo keyboard shortcut names and defaults.
/// Shortcuts defined here are passed into `KairoCommandCatalog` and `RecordingToolbarCatalog`
/// so menus, tooltips, local shortcut bridges, and global hotkeys never duplicate key definitions.
///
/// Character-based defaults (like `⌘,`, `⌘Z`, `⌘Q`) are resolved against the user's active
/// keyboard layout via `KeyboardShortcuts.Shortcut.forCharacter(_:modifiers:)` so AZERTY/QWERTZ
/// layouts receive the expected character rather than physical US-ANSI keycodes.
public enum KairoShortcuts {
    private static let layoutVersionKey = "kairo.shortcuts.layoutDefaultsVersion"
    private static let currentLayoutVersion = 2

    public static let allNames: [KeyboardShortcuts.Name] = [
        // App & Window
        .appToggleToolbar,
        .windowOpenLibrary,
        .windowOpenRecording,
        .windowOpenSettings,
        .appQuit,

        // Editor
        .editorCommandBar,
        .editorUndo,
        .editorRedo,
        .editorSave,
        .editorExport,
        .editorClearSelectionOrCrop,

        // Timeline
        .timelineSplitAtPlayhead,
        .timelineAddZoom,
        .timelineAddMask,
        .timelineAddLayout,
        .timelineDeleteSelection,
        .timelineZoomIn,
        .timelineZoomOut,

        // Playback
        .playbackTogglePlay,
        .playbackPreviousFrame,
        .playbackNextFrame,
        .playbackToggleLoop,

        // Recording Toolbar
        .recordingToggle,
        .recordingTogglePause,
    ]

    /// Migrates uncustomized shortcuts that were previously persisted with hardcoded US-ANSI
    /// keycodes (`kVK_ANSI_Comma`, `kVK_ANSI_Z`, `kVK_ANSI_Q`, etc.) to layout-resolved defaults.
    @MainActor
    public static func migrateLegacyANSIDefaultsIfNeeded(userDefaults: UserDefaults = .standard) {
        let savedVersion = userDefaults.integer(forKey: layoutVersionKey)
        guard savedVersion < currentLayoutVersion else { return }

        let legacyANSIDefaults: [(KeyboardShortcuts.Name, KeyboardShortcuts.Shortcut)] = [
            (.windowOpenLibrary, .init(.l, modifiers: .command)),
            (.windowOpenRecording, .init(.o, modifiers: .command)),
            (.windowOpenSettings, .init(.comma, modifiers: .command)),
            (.appQuit, .init(.q, modifiers: .command)),
            (.editorUndo, .init(.z, modifiers: .command)),
            (.editorRedo, .init(.z, modifiers: [.command, .shift])),
            (.editorSave, .init(.s, modifiers: .command)),
            (.editorExport, .init(.e, modifiers: .command)),
        ]

        for (name, legacyShortcut) in legacyANSIDefaults {
            if KeyboardShortcuts.getShortcut(for: name) == legacyShortcut,
               let layoutDefault = name.defaultShortcut {
                KeyboardShortcuts.setShortcut(layoutDefault, for: name)
            }
        }

        userDefaults.set(currentLayoutVersion, forKey: layoutVersionKey)
    }

    /// Resets every registered Kairo shortcut back to its default binding.
    public static func resetAllToDefaults() {
        KeyboardShortcuts.reset(allNames)
    }

    /// Resolves the keyboard-layout lookups behind every registered shortcut once, so the first
    /// Command Bar, tooltip, or menu render never pays for them on the main thread.
    @MainActor
    public static func prewarmRenderCache() {
        for name in allNames {
            guard let shortcut = name.shortcut else { continue }
            _ = shortcut.displayString
            _ = shortcut.swiftUIKeyEquivalent
        }
    }

    fileprivate static func layoutShortcut(
        _ character: Character,
        fallbackKey: KeyboardShortcuts.Key,
        modifiers: NSEvent.ModifierFlags = []
    ) -> KeyboardShortcuts.Shortcut {
        let resolved: KeyboardShortcuts.Shortcut?
        if Thread.isMainThread {
            resolved = MainActor.assumeIsolated {
                KeyboardShortcuts.Shortcut.forCharacter(character, modifiers: modifiers)
            }
        } else {
            resolved = DispatchQueue.main.sync {
                KeyboardShortcuts.Shortcut.forCharacter(character, modifiers: modifiers)
            }
        }
        return resolved ?? KeyboardShortcuts.Shortcut(fallbackKey, modifiers: modifiers)
    }
}

extension KeyboardShortcuts.Name {
    // MARK: - App & Window
    public static let appToggleToolbar = Self("app.toggle-toolbar")
    public static let windowOpenLibrary = Self(
        "window.open-library",
        default: KairoShortcuts.layoutShortcut("l", fallbackKey: .l, modifiers: .command)
    )
    public static let windowOpenRecording = Self(
        "window.open-recording",
        default: KairoShortcuts.layoutShortcut("o", fallbackKey: .o, modifiers: .command)
    )
    public static let windowOpenSettings = Self(
        "window.open-settings",
        default: KairoShortcuts.layoutShortcut(",", fallbackKey: .comma, modifiers: .command)
    )
    public static let appQuit = Self(
        "app.quit",
        default: KairoShortcuts.layoutShortcut("q", fallbackKey: .q, modifiers: .command)
    )

    // MARK: - Editor
    public static let editorCommandBar = Self(
        "editor.command-bar",
        default: KairoShortcuts.layoutShortcut("k", fallbackKey: .k, modifiers: .command)
    )
    public static let editorUndo = Self(
        "editor.undo",
        default: KairoShortcuts.layoutShortcut("z", fallbackKey: .z, modifiers: .command)
    )
    public static let editorRedo = Self(
        "editor.redo",
        default: KairoShortcuts.layoutShortcut("z", fallbackKey: .z, modifiers: [.command, .shift])
    )
    public static let editorSave = Self(
        "editor.save",
        default: KairoShortcuts.layoutShortcut("s", fallbackKey: .s, modifiers: .command)
    )
    public static let editorExport = Self(
        "editor.export",
        default: KairoShortcuts.layoutShortcut("e", fallbackKey: .e, modifiers: .command)
    )
    public static let editorClearSelectionOrCrop = Self("editor.clear-selection-or-crop", default: .init(.escape))

    // MARK: - Timeline
    public static let timelineSplitAtPlayhead = Self("timeline.split-at-playhead")
    public static let timelineAddZoom = Self("timeline.add-zoom")
    public static let timelineAddMask = Self("timeline.add-mask")
    public static let timelineAddLayout = Self("timeline.add-layout")
    public static let timelineDeleteSelection = Self("timeline.delete-selection", default: .init(.delete))
    public static let timelineZoomIn = Self("timeline.zoom-in")
    public static let timelineZoomOut = Self("timeline.zoom-out")

    // MARK: - Playback
    public static let playbackTogglePlay = Self("playback.toggle-play", default: .init(.space))
    public static let playbackPreviousFrame = Self("playback.previous-frame", default: .init(.leftArrow))
    public static let playbackNextFrame = Self("playback.next-frame", default: .init(.rightArrow))
    public static let playbackToggleLoop = Self("playback.toggle-loop")

    // MARK: - Recording Toolbar
    public static let recordingToggle = Self("recording.toggle")
    public static let recordingTogglePause = Self("recording.toggle-pause")
}
