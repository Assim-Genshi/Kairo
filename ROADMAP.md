# Roadmap

Kairo is in active beta. Much of the underlying recording engine already exists in `core/kairo-engine` and `core/kairo-core` (adapted from [Glide](https://github.com/michaelshimeles/glide)), so a large portion of upcoming work is wiring existing backend capabilities into the SwiftUI frontend, expanding settings, and refining the interface.

Items below are grouped by area rather than fixed dates.

## Recording toolbar "More" menu

Add a compact "More" button and popover to the floating recording toolbar (`swift/KairoApp/Sources/KairoFeatures/RecordingToolbar/RecordingToolbarView.swift`) to expose pre-recording options without crowding the main bar. Most of these flags already exist in `RecordOptionsDto` and `RecordingToolbarModel` and need UI controls:

- Keystroke recording toggle (`record_keys`) with an explicit Input Monitoring permission prompt flow, plus quick access to the global start/stop recording shortcut.
- Frame rate selector (`fps`, such as 30 fps and 60 fps).
- 3-second pre-recording countdown toggle and visual 3-2-1 countdown state (`countdownSeconds` is already modeled in `RecordingToolbarModel`).
- Hide Dock while recording (`hide_dock`).
- Hide desktop icons while recording (`hide_desktop_icons`).
- Audio input device selector (`mic_id`) and live microphone level meter (`MicMeterHandle`).

## Camera recording support

Camera capture, camera device discovery (`DevicesDto.cameras`), and live setup preview (`LivePreviewHandle`) are already implemented in the Rust core, and the Editor already has camera bubble styling and layout override tracks. Remaining work:

- Add a camera toggle and camera device picker to the recording toolbar.
- Pass `camera_enabled`, `camera_id`, and initial `camera_style_json` when starting a recording.
- Surface camera permission prompts cleanly alongside Screen Recording and Microphone checks.
- Wire a live camera preview bubble before and during recording.

## iPhone and iPad screen recording

USB-connected iOS and iPadOS device discovery (`DevicesDto.ios_devices`) and device capture (`RecordTargetDto.device`) exist in `kairo-core`. Remaining work:

- Expose connected iPhone and iPad devices as a capture source in the recording toolbar and target menu.
- Handle connect/disconnect refreshes and recording handoff into `.kairo` projects.

## Window and capture helpers

- Window resize presets (`resize_target_window` is already exported in `kairo-core`) to snap a chosen window to standard aspect ratios before recording.
- Custom save directory and project naming options (`output_dir` and `project_name`).

## UI, layout, and settings expansion

- Expand the Settings window beyond appearance controls to cover default capture preferences, global keyboard shortcuts, audio and camera defaults, storage paths, and export defaults.
- Refine the Editor layout and inspector ergonomics, including smoother split/panel resizing, cleaner timeline interactions, and visual polish across light, dark, and translucent modes.
- Improve keyboard shortcut discoverability and customization.

## Beta stability and bug fixes

- Fix edge cases in window and area selection across multi-monitor setups.
- Tighten audio/video playback synchronization, undo/redo reliability, and export error reporting.
- Gather real-world testing feedback from beta users.

## Feedback and bug reports

If you hit a bug or want to suggest an addition to this roadmap, please open an issue at [GitHub Issues](https://github.com/Assim-Genshi/Kairo/issues).
