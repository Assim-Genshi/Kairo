<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="swift/KairoApp/Sources/KairoDesignSystem/Resources/Assets/icons/dark.iconset/icon_128x128@2x.png" />
    <source media="(prefers-color-scheme: light)" srcset="swift/KairoApp/Sources/KairoDesignSystem/Resources/Assets/icons/light.iconset/icon_128x128@2x.png" />
    <img alt="Kairo app icon" src="swift/KairoApp/Sources/KairoDesignSystem/Resources/Assets/icons/light.iconset/icon_128x128@2x.png" width="112" height="112" />
  </picture>

  <h1>Kairo</h1>

  <p>
    <img alt="macOS 14+ (Intel & Apple Silicon)" src="https://img.shields.io/badge/macOS-14%2B%20(Intel%20%26%20Apple%20Silicon)-141417?style=flat-square&logo=apple&logoColor=white" />
    <img alt="SwiftUI" src="https://img.shields.io/badge/SwiftUI-5.10%2B-FB530B?style=flat-square&logo=swift&logoColor=white" />
    <img alt="Rust" src="https://img.shields.io/badge/Rust-Capture%20%26%20Core-1B1B1D?style=flat-square&logo=rust&logoColor=white" />
    <img alt="Metal" src="https://img.shields.io/badge/Metal-60fps-575762?style=flat-square" />
    <img alt="License: MIT OR Apache-2.0" src="https://img.shields.io/badge/License-MIT%20%2F%20Apache--2.0-575762?style=flat-square" />
  </p>
</div>

Kairo is a native macOS screen recorder and product-video editor built with SwiftUI on top of a Rust capture and rendering engine. It pairs a focused, tactile macOS interface with a GPU-accelerated compositor, multi-track timeline, and hardware video encoding.

This project would not be possible without [Glide](https://github.com/michaelshimeles/glide). Kairo's capture stack, spring motion engine, Metal compositor, timeline model, and export pipeline come directly from Glide and [rec-rs](https://github.com/michaelshimeles/rec-rs), rebuilt around a native SwiftUI frontend.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="tools/github-showcase-dark.webp" />
    <source media="(prefers-color-scheme: light)" srcset="tools/github-showcase-light.webp" />
    <img alt="Kairo Studio Editor" src="tools/github-showcase-dark.webp" width="840" />
  </picture>
</p>

## Install

1. Download the latest release from [GitHub Releases](https://github.com/Assim-Genshi/Kairo/releases).
2. Unpack the archive (if zipped) and drag **Kairo.app** into your **Applications** folder.

> **macOS Gatekeeper notice**
>
> Kairo is not signed or notarized with a paid Apple Developer account yet, so macOS Gatekeeper will block it on first launch (*"Apple could not verify Kairo"* or *"Kairo is damaged and can't be opened"*).
>
> **Option A — Terminal (fastest):**
> ```sh
> xattr -cr /Applications/Kairo.app
> ```
> Then open Kairo normally.
>
> **Option B — System Settings:**
> 1. Try opening **Kairo.app** once and dismiss the Gatekeeper dialog.
> 2. Open **System Settings → Privacy & Security**, scroll down to **Security**, and click **Open Anyway**.
>
> On your first capture, macOS will also prompt for **Screen Recording** (and **Microphone**, if enabled) under **System Settings → Privacy & Security**.

## Beta status

Kairo is currently in beta. Parts of the app are still changing, rough edges remain, and things may break. Bug reports, crash logs, and usability feedback are genuinely appreciated. If something breaks or behaves unexpectedly, please open an issue on [GitHub Issues](https://github.com/Assim-Genshi/Kairo/issues) with your macOS version and steps to reproduce.

## Features

### Recording

- Floating recording toolbar with Full Screen, Window, and Area capture modes.
- Visual window picker with live refresh, custom area selection with aspect readouts, and manual display/window menu pickers that remember recent choices.
- Microphone and system audio toggles, live elapsed timer, and pause/resume controls.
- Light, dark, and system appearance with optional translucent surfaces, canvas dot grid, and selectable icon styles.

### Editing and export

- Standalone Studio Editor window and Project Library for `.kairo` packages, with backwards-compatible reading of `.glide` packages.
- Live 60fps Metal preview rendered directly to a `CAMetalLayer` without frame copies across FFI.
- Multi-track timeline supporting video clips with source-bound trimming, smooth cursor-only glide transitions across cuts, zoom blocks, privacy masks with exposure warnings, voice-over narration, and camera layout overrides.
- Visual inspector panels for backgrounds (procedural wallpapers, gradients, solid colors, custom or desktop images), device frames, cropping, drop shadows, cursor skins and spring physics, camera bubbles, captions (Apple Speech and local Whisper models), audio mixing and background music, keystroke badges, motion blur, auto-zoom generation, and typing speed-up.
- Reusable style presets and hardware-accelerated export to MP4 (H.264, HEVC, ProRes 4444) and animated GIF.

## Roadmap

Several major features already exist in the Rust backend and are queued to be wired into the SwiftUI interface:

- Webcam capture and live camera setup.
- A "More" menu in the recording toolbar (`RecordingToolbarView`) for pre-recording options including recording shortcuts and keystroke capture, frame rate selection, a 3-second countdown, and hiding the Dock or desktop icons.
- USB iPhone and iPad screen recording.
- Expanded application settings and ongoing layout and UI refinements.

See [ROADMAP.md](ROADMAP.md) for the full breakdown.

## Architecture

- `core/kairo-engine`: UI-free Rust backend handling ScreenCaptureKit and AVFoundation capture, spring physics, `wgpu`/Metal compositing, VideoToolbox encoding, Apple Speech and Whisper transcription, and headless editor sessions.
- `core/kairo-core`: UniFFI and C-ABI `CAMetalLayer` bridge compiled into `KairoCore.xcframework`.
- `swift/KairoKit`: Swift package wrapping `KairoCore.xcframework`, typed `Codable` project and settings models, and `KairoMetalView`.
- `swift/KairoApp`: Native SwiftUI macOS application (`KairoDesignSystem`, `KairoFeatures`, and `KairoApp`) with bundled [Kubai Icons](https://icons.kubai.design/).

Component, token, capture, editor, and signing guides live in [docs/README.md](docs/README.md).

## Requirements

- macOS 14.0 or later.
- Xcode or Swift 5.10+ toolchain.
- Rust toolchain (only needed when rebuilding `KairoCore.xcframework`).

## Building from source

Build and sign the standalone `.app` bundle into `dist/kairo.app`:

```sh
./build.sh              # incremental debug build
./build.sh --release    # optimized release build
./build.sh --open       # build and launch dist/kairo.app
```

Rebuild the Rust core and regenerate UniFFI bindings when modifying `core/`:

```sh
./scripts/build-core.sh              # host-arch debug XCFramework
./scripts/build-core.sh --release    # host-arch release XCFramework
./scripts/build-core.sh --universal  # universal arm64 + x86_64 release XCFramework
```

Cargo build artifacts stay outside the repository in `~/.cache/cargo-target/kairo`. See [docs/permissions.md](docs/permissions.md) for signing details so macOS Screen Recording and Microphone permissions persist across rebuilds.

## Acknowledgements

- [Glide](https://github.com/michaelshimeles/glide): Kairo exists because of Glide. Its capture, rendering, spring motion, timeline, and export engine form the core of this app.
- [rec-rs](https://github.com/michaelshimeles/rec-rs): Capture and pipeline foundation shared with Glide.
- [whisper.cpp](https://github.com/ggml-org/whisper.cpp) via `whisper-rs`: Local speech-to-text transcription for captions (MIT).
- [Kubai Icons](https://icons.kubai.design/): Iconography across the app (MIT).

## License

Dual-licensed under MIT OR Apache-2.0.
