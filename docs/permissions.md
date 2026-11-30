# macOS Permissions & Stable Signing

## Why macOS Previously Re-Prompted on Every Build

macOS TCC stores Screen Recording grants against an app's **designated code-signing requirement**.
- Running an unbundled SwiftPM executable (`swift run` or Xcode's bare executable target) has no `.app` bundle or stable `CFBundleIdentifier`.
- Signing an `.app` bundle with plain ad-hoc `codesign --sign -` sets the designated requirement to the executable's `cdhash`, which changes on every recompile—so System Settings still shows Kairo toggled ON while `CGPreflightScreenCaptureAccess()` returns `false`.

## How `build.sh` Fixes It

`./build.sh` packages `dist/kairo.app` with bundle ID `com.kairo.app` and:
1. Auto-selects your `Apple Development` / `Developer ID Application` certificate from the keychain and applies `support/entitlements.plist` (camera & microphone).
2. If ad-hoc signing (`-`) is used, pins the requirement explicitly to the bundle identifier (`-r='designated => identifier "com.kairo.app"'`) so grants survive rebuilds.

Always test recording from the signed bundle (`./build.sh --debug --open` or `open dist/kairo.app`), not from `swift run`.
