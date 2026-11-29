# Kairo

Native macOS screen recorder and product-video editor built on a Rust core (`kairo-core` / `KairoCore.xcframework`) and a SwiftUI macOS frontend (`KairoKit` + `KairoApp`).

## Architecture

- `core/kairo-engine` — UI-free Rust backend (frame/spring engine, `wgpu`/Metal compositor, ScreenCaptureKit/AVFoundation capture, VideoToolbox export, Whisper/Apple Speech transcription, and headless session controllers).
- `core/kairo-core` — UniFFI + C-ABI `CAMetalLayer` bridge compiled into `KairoCore.xcframework`.
- `swift/KairoKit` — Swift Package wrapping `KairoCore.xcframework`, `Codable` project/settings models, and `KairoMetalView` (`NSViewRepresentable` zero-copy Metal surface).
- `swift/KairoApp` — Minimal SwiftUI macOS shell wired to `KairoKit` (ready for UI implementation).
- `tools/icons` — [Kubai Icons](https://icons.kubai.design/docs/) (`kubai-icons`) asset pipeline for exporting crisp SVG icons into `KairoKit` (used instead of SF Symbols).

## Building `KairoCore.xcframework`

```sh
./scripts/build-core.sh              # fast host-arch debug build
./scripts/build-core.sh --release    # host-arch release build
./scripts/build-core.sh --universal  # universal x86_64 + arm64 release XCFramework
```

Build artifacts are stored outside the repository in `~/.cache/cargo-target/kairo`.

## Syncing Kubai Icons

```sh
cd tools/icons
npm install
# Add icon names to tools/icons/icons.manifest.json, then run:
npm run export
```

## Credits

The Rust capture, rendering, timeline, and export engine is adapted from [Glide](https://github.com/michaelshimeles/glide) and [rec-rs](https://github.com/michaelshimeles/rec-rs) (MIT OR Apache-2.0). Captions use [whisper.cpp](https://github.com/ggml-org/whisper.cpp) (MIT) via `whisper-rs`. Icons use [Kubai Icons](https://icons.kubai.design/) (MIT).

License: MIT OR Apache-2.0.
