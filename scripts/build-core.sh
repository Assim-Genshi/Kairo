#!/bin/sh
# Build `kairo-core` dynamic framework (`kairo_coreFFI.framework`), generate UniFFI
# Swift bindings, and package `swift/KairoKit/Artifacts/KairoCore.xcframework`.
#
# Usage:
#   ./scripts/build-core.sh              # fast host-arch debug build
#   ./scripts/build-core.sh --release    # host-arch release build
#   ./scripts/build-core.sh --universal  # universal x86_64 + aarch64 release XCFramework
set -eu

cd "$(dirname "$0")/.."
. scripts/env.sh

PROFILE="debug"
UNIVERSAL=0
for arg in "$@"; do
    case "$arg" in
        --release) PROFILE="release" ;;
        --universal) PROFILE="release"; UNIVERSAL=1 ;;
        --debug) PROFILE="debug" ;;
        *) echo "unknown flag: $arg" >&2; exit 1 ;;
    esac
done

CARGO_FLAGS=""
if [ "$PROFILE" = "release" ]; then
    CARGO_FLAGS="--release"
fi

MIN_MACOS="${MACOSX_DEPLOYMENT_TARGET:-14.0}"
FRAMEWORK_NAME="kairo_coreFFI"
STAGE="$CARGO_TARGET_DIR/xcframework-stage"
rm -rf "$STAGE"
mkdir -p "$STAGE/swift"

if [ "$UNIVERSAL" -eq 1 ]; then
    echo "==> Building kairo-core dylib (universal: x86_64 + aarch64, release)"
    cargo build -p kairo-core --lib --release --target x86_64-apple-darwin
    cargo build -p kairo-core --lib --release --target aarch64-apple-darwin
    DYLIB_PATH="$STAGE/libkairo_core.dylib"
    lipo -create \
        "$CARGO_TARGET_DIR/x86_64-apple-darwin/release/libkairo_core.dylib" \
        "$CARGO_TARGET_DIR/aarch64-apple-darwin/release/libkairo_core.dylib" \
        -output "$DYLIB_PATH"
    BINDGEN_LIB="$CARGO_TARGET_DIR/x86_64-apple-darwin/release/libkairo_core.dylib"
else
    HOST_ARCH="$(uname -m)"
    echo "==> Building kairo-core dylib (host: $HOST_ARCH, $PROFILE)"
    cargo build -p kairo-core --lib $CARGO_FLAGS
    DYLIB_PATH="$CARGO_TARGET_DIR/$PROFILE/libkairo_core.dylib"
    BINDGEN_LIB="$DYLIB_PATH"
fi

echo "==> Generating UniFFI Swift bindings"
cargo run -p kairo-core --bin uniffi-bindgen -- generate \
    --library "$BINDGEN_LIB" \
    --language swift \
    --out-dir "$STAGE/swift"

echo "==> Assembling $FRAMEWORK_NAME.framework"
FW_DIR="$STAGE/$FRAMEWORK_NAME.framework"
FW_VER="$FW_DIR/Versions/A"
mkdir -p "$FW_VER/Headers" "$FW_VER/Modules" "$FW_VER/Resources"

cp "$DYLIB_PATH" "$FW_VER/$FRAMEWORK_NAME"
install_name_tool -id "@rpath/$FRAMEWORK_NAME.framework/Versions/A/$FRAMEWORK_NAME" "$FW_VER/$FRAMEWORK_NAME"
# Strip local/debug symbols from release dylib while keeping all exported FFI symbols intact.
if [ "$PROFILE" = "release" ]; then
    strip -x "$FW_VER/$FRAMEWORK_NAME"
fi

cp "$STAGE/swift/kairo_coreFFI.h" "$FW_VER/Headers/kairo_coreFFI.h"
cp core/kairo-core/include/kairo_metal.h "$FW_VER/Headers/kairo_metal.h"

cat > "$FW_VER/Modules/module.modulemap" <<'EOF'
framework module kairo_coreFFI {
    header "kairo_coreFFI.h"
    header "kairo_metal.h"
    export *
}
EOF

cat > "$FW_VER/Resources/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>${FRAMEWORK_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>com.kairo.core</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${FRAMEWORK_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>FMWK</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>${MIN_MACOS}</string>
</dict>
</plist>
EOF

ln -s A "$FW_DIR/Versions/Current"
ln -s "Versions/Current/$FRAMEWORK_NAME" "$FW_DIR/$FRAMEWORK_NAME"
ln -s Versions/Current/Headers "$FW_DIR/Headers"
ln -s Versions/Current/Modules "$FW_DIR/Modules"
ln -s Versions/Current/Resources "$FW_DIR/Resources"

OUT_XC="swift/KairoKit/Artifacts/KairoCore.xcframework"
OUT_BINDINGS="swift/KairoKit/Sources/KairoCoreBindings"
rm -rf "$OUT_XC" "$OUT_BINDINGS"
mkdir -p "$(dirname "$OUT_XC")" "$OUT_BINDINGS"

cp "$STAGE/swift/kairo_core.swift" "$OUT_BINDINGS/kairo_core.swift"

echo "==> Creating $OUT_XC"
xcodebuild -create-xcframework \
    -framework "$FW_DIR" \
    -output "$OUT_XC" >/dev/null

echo "==> Ready: $OUT_XC ($(du -sh "$OUT_XC" | awk '{print $1}'))"
echo "    Bindings: $OUT_BINDINGS/kairo_core.swift"
