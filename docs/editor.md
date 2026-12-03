# Kairo Editor Architecture

Kairo's video editor is a standalone macOS Studio window powered by Rust's `kairo-engine` GPU renderer (`wgpu`/Metal) and UniFFI bindings (`KairoKit`), with a native SwiftUI 3-row workspace (`swift/KairoApp/Sources/KairoFeatures/Editor/`).

## Package Format (`.kairo`)

- Recordings save as `.kairo` bundle packages under `~/Movies/Kairo/` (with full backwards-compatible reading of legacy `.glide` packages).
- `build.sh` registers `com.kairo.project` (`LSTypeIsPackage = true`) in `Info.plist` so Finder treats `.kairo` folders as single document packages that open directly in Kairo Editor on double-click.
- Presets and Whisper models live under `~/Library/Application Support/Kairo/{presets,models}`.

## Entry Points

The floating recording toolbar stays capture-only. Users open the Editor via:

1. **Post-recording handoff** — stopping a recording automatically opens the saved `.kairo` package in a new Editor window.
2. **Menu bar & App commands** — `Open Library… (⌘L)`, `Open Recording… (⌘O)`, and the `Recent Recordings` submenu.
3. **Finder** — double-clicking any `.kairo` (or legacy `.glide`) package invokes `application(_:open:)`.

## 3-Row Studio Layout

```
┌──────────────────┬──────────────────────────────────────┐
│ Row 1 (Top-Left) │ Row 1 (Top-Right)                    │
│ EditorSidebarView│ EditorPreviewPaneView (60fps Metal)  │
│ (Rail + Panels)  │ + Mask / Zoom Target / Crop overlays │
├──────────────────┴──────────────────────────────────────┤
│ Row 2 (Middle): EditorToolbarView                       │
│ Library · Undo/Redo · Split/+Zoom/+Mask · Play · Export │
├─────────────────────────────────────────────────────────┤
│ Row 3 (Bottom): EditorTimelineView                      │
│ Fixed track headers + scrollable ruler, tracks, seams   │
└─────────────────────────────────────────────────────────┘
```

## Folder Layout (`Sources/KairoFeatures/Editor/`)

- `Model/` — `EditorModel`, `EditorSelection`, `EditorSidebarTab`, `EditorTimecodeFormatter`, `EditorWallpaperCatalog`, `EditorExportState`.
- `Window/` — `EditorWindowController`, `EditorWindowManager`.
- `Library/` — `ProjectLibraryView`, `ProjectLibraryCardView`, `ProjectLibraryModel`, `ProjectLibrarySortOrder`, `ProjectLibraryWindowController`.
- `Workspace/` — `EditorWorkspaceView` (3-row root layout + keyboard shortcuts).
- `Preview/` — `EditorPreviewPaneView`, `PreviewMaskOverlayView`, `PreviewZoomTargetOverlayView`, `PreviewCropOverlayView`.
- `Toolbar/` — `EditorToolbarView`, `EditorPresetsMenuView`.
- `Sidebar/` — `EditorSidebarView`, `EditorSidebarRailView`, `SpringCurvePreviewView`, `Style/` (7 visual style inspectors), `Selection/` (6 contextual selection inspectors).
- `Timeline/` — `TimelineCoordinateSpace`, `TimelineSnapEngine`, `EditorTimelineView`, `Ruler/`, `Playhead/`, `Seams/`, `Tracks/` (shared color-parameterized `TimelineTrackBlockView`, `TimelineTrackHeaderView`, `TimelineTrackStyle`, plus Clips, Zoom, Mask, Exposure strip, Voice-Over, and Camera Layout tracks).
- `Export/` — `EditorExportSheetView`.

## Key Engine & Preview Features

- **Zero-copy 60fps Metal preview** — `KairoMetalView` uses macOS 14 `NSView.displayLink(target:selector:)` during playback to query `EditorHandle.playheadMs()` and draw directly into the `CAMetalLayer` without 60Hz SwiftUI view invalidations.
- **Cursor-only cut transitions** — Each slice carries `cursor_transition` (`CursorTransition::Glide { duration_ms }` default 350ms, or `None`). Screen video cuts cleanly across the seam while `Scene::cursor_values()` glides only the cursor with a $C^2$ quintic ease, tilt, and motion blur — identical in preview and export.
- **Clean source-bound trimming & deferred audio rebuild** — Trimming an un-split recording auto-materializes `slices[0]` via `ensureSlices()`, clamps cleanly to neighbor clips and `[0, sourceDuration]`, skips audio mix rebuilds during active drags (`rebuildAudio: false`), and flushes once on mouse-up (`flushAudioRebuild()`).
