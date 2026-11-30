# Capture Targets (Full Screen, Window, Area)

## Architecture

Capture target discovery and selection are split into three isolated layers:

1. **Rust Data Layer (`core/kairo-engine/src/session/window_catalog.rs`, `core/kairo-core/src/api/capture_targets.rs`)**
   - `list_pickable_windows()` projects ScreenCaptureKit windows into **display-local top-left point coordinates**, filters out Kairo's own process and windows smaller than `40×40` pt, and sorts front-to-back via CoreGraphics z-order (`winsize::front_to_back()`).
   - `list_display_frames()` returns active `CGDirectDisplayID` frames and backing scales.
2. **Swift Services & State Machine (`swift/KairoApp/Sources/KairoFeatures/CaptureTargets/`)**
   - `CapturePermissionService` — preflights Screen Recording & Microphone permissions via `KairoClient` before opening pickers or starting ScreenCaptureKit.
   - `WindowCatalogService` — fetches pickable windows off the main actor.
   - `WindowMatcher` — deduplicates multi-display windows for the manual menu and reconciles persisted windows across relaunches (exact ID → app + title → frontmost app).
   - `DisplayService` — enumerates connected `DisplayOption` entries and resolves whichever display the toolbar is on (`NSScreen` ↔ `CGDirectDisplayID`).
   - `CapturePreferencesStore` — persists capture mode, selected display, selected window, selected area, and audio toggles in `UserDefaults`.
   - `CaptureSelectionCoordinator` — `@MainActor @Observable` state machine managing `idle | pickingWindow(recordAfter) | pickingArea(recordAfter)`, live window catalog refresh, saved-area remapping/clamping across display changes, re-selection via `KairoSegmentedTabs.onReselect`, and Esc-revert behaviour.
   - `CaptureTargetResolver` — pure `CaptureTarget` → `RecordTargetDto` mapper.
3. **SwiftUI Overlays & Target Pill (`WindowPicker/`, `AreaPicker/`, `Picking/`, `Shared/`, `RecordingToolbar/RecordingTargetPillView.swift`)**
   - `RecordingTargetPillView` renders inside the toolbar's reserved `LayoutTokens.HintPill.slotHeight` slot: displays `KairoHintPill` when an error/permission notice is active, or `KairoMenuPill` in Full Screen and Window modes to manually select a display or window (with hover/workspace/periodic live refresh).
   - `PickerOverlayController` creates one borderless transparent `PickerOverlayWindow` (`level = .floating`, `sharingType = .none`) per display using `FirstMouseHostingView`, and dynamically rebuilds overlays when displays connect, disconnect, or resize. `FloatingToolbarPanel` sits at `.floating + 1` so toolbar tabs and the selector pill remain clickable while overlays are active.
   - `WindowPickerOverlayView` dims around the hovered window via `DimCutoutShape`, outlines inactive windows, refreshes continuously while open so newly appearing windows show up automatically, and selects the frontmost window at the exact click point (`SpatialTapGesture`).
   - `AreaPickerOverlayView` always reopens pre-populated with any saved area (remapped and clamped if its original display disconnected), supports drag-to-draw, drag-to-move, corner resizing, cross-display selection, `"W × H"` dimension pill, and Confirm / Cancel (`Return` / `Esc`).
