# Source this before running cargo commands: `. scripts/env.sh`
# Keeps Cargo build artifacts out of the repo and sets SDKROOT + deployment target for whisper.cpp CMake builds.
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$HOME/.cache/cargo-target/kairo}"
export MACOSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET:-14.0}"
if [ -z "${SDKROOT:-}" ]; then
    sdk="$(xcode-select -p 2>/dev/null)/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk"
    if [ -d "$sdk" ]; then export SDKROOT="$sdk"; fi
fi
export PATH="$HOME/.cargo/bin:$HOME/.local/bin:/Applications/CMake.app/Contents/bin:/usr/local/bin:/opt/homebrew/bin:$PATH"
