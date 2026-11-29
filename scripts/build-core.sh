#!/bin/sh
# Build `kairo-core` static library, generate UniFFI Swift bindings, and package
# `swift/KairoKit/Artifacts/KairoCore.xcframework`.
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

STAGE="$CARGO_TARGET_DIR/xcframework-stage"
rm -rf "$STAGE"
mkdir -p "$STAGE/headers" "$STAGE/swift"

if [ "$UNIVERSAL" -eq 1 ]; then
    echo "==> Building kairo-core (universal: x86_64 + aarch64, release)"
    cargo build -p kairo-core --lib --release --target x86_64-apple-darwin
    cargo build -p kairo-core --lib --release --target aarch64-apple-darwin
    LIB_PATH="$STAGE/libkairo_core.a"
    lipo -create \
        "$CARGO_TARGET_DIR/x86_64-apple-darwin/release/libkairo_core.a" \
        "$CARGO_TARGET_DIR/aarch64-apple-darwin/release/libkairo_core.a" \
        -output "$LIB_PATH"
    BINDGEN_LIB="$CARGO_TARGET_DIR/x86_64-apple-darwin/release/libkairo_core.a"
else
    HOST_ARCH="$(uname -m)"
    echo "==> Building kairo-core (host: $HOST_ARCH, $PROFILE)"
    cargo build -p kairo-core --lib $CARGO_FLAGS
    LIB_PATH="$CARGO_TARGET_DIR/$PROFILE/libkairo_core.a"
    BINDGEN_LIB="$LIB_PATH"
fi

echo "==> Generating UniFFI Swift bindings"
cargo run -p kairo-core --bin uniffi-bindgen -- generate \
    --library "$BINDGEN_LIB" \
    --language swift \
    --out-dir "$STAGE/swift"

cp "$STAGE/swift/kairo_coreFFI.h" "$STAGE/headers/kairo_coreFFI.h"
cp core/kairo-core/include/kairo_metal.h "$STAGE/headers/kairo_metal.h"

cat > "$STAGE/headers/module.modulemap" <<'EOF'
module kairo_coreFFI {
    header "kairo_coreFFI.h"
    header "kairo_metal.h"
    export *
}
EOF

OUT_XC="swift/KairoKit/Artifacts/KairoCore.xcframework"
OUT_BINDINGS="swift/KairoKit/Sources/KairoCoreBindings"
rm -rf "$OUT_XC" "$OUT_BINDINGS"
mkdir -p "$(dirname "$OUT_XC")" "$OUT_BINDINGS"

cp "$STAGE/swift/kairo_core.swift" "$OUT_BINDINGS/kairo_core.swift"

echo "==> Creating $OUT_XC"
xcodebuild -create-xcframework \
    -library "$LIB_PATH" \
    -headers "$STAGE/headers" \
    -output "$OUT_XC" >/dev/null

echo "==> Ready: $OUT_XC"
echo "    Bindings: $OUT_BINDINGS/kairo_core.swift"
