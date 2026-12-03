#!/usr/bin/env bash
# Build `swift/KairoApp` and package it as a standalone macOS `kairo.app` bundle.
#
# Usage:
#   ./build.sh                       # release host-arch build -> dist/kairo.app
#   ./build.sh --debug               # debug host-arch build -> dist/kairo.app
#   ./build.sh --universal           # universal (arm64 + x86_64) release build
#   ./build.sh --rebuild-core        # also rebuild KairoCore.xcframework first
#   ./build.sh -o ./kairo.app        # write app bundle to a custom path
#   ./build.sh --sign "Developer ID Application: ..."
#   ./build.sh --no-sign             # skip codesign step
#   ./build.sh --open                # open the resulting kairo.app after building
set -euo pipefail

CALLER_PWD="$(pwd)"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -f "$ROOT_DIR/scripts/env.sh" ]; then
    # shellcheck disable=SC1091
    . "$ROOT_DIR/scripts/env.sh"
fi

CONFIG="release"
UNIVERSAL=0
REBUILD_CORE=0
SIGN=1
SIGN_IDENTITY="${CODESIGN_IDENTITY:-}"
OPEN_APP=0
OUTPUT_PATH="$ROOT_DIR/dist/kairo.app"

APP_NAME="Kairo"
EXECUTABLE_NAME="KairoApp"
BUNDLE_ID="${BUNDLE_ID:-com.kairo.app}"
APP_VERSION="${APP_VERSION:-0.1.0}"
BUILD_NUMBER="${BUILD_NUMBER:-1}"
MIN_MACOS="${MACOSX_DEPLOYMENT_TARGET:-14.0}"

usage() {
    cat <<'EOF'
Usage: ./build.sh [options]

Options:
  --release           Build Swift app in release configuration (default)
  --debug             Build Swift app in debug configuration
  --universal         Build universal binary (arm64 + x86_64, release)
  --rebuild-core      Force rebuilding KairoCore.xcframework via scripts/build-core.sh
  -o, --output PATH   Output .app bundle path (default: dist/kairo.app)
  --sign IDENTITY     Codesign identity (default: auto-detect Apple Development / Developer ID, or "-" ad-hoc)
  --no-sign           Skip codesigning the .app bundle
  --open              Launch the built .app bundle when finished
  -h, --help          Show this help message
EOF
}

while [ $# -gt 0 ]; do
    case "$1" in
        --release)
            CONFIG="release"
            ;;
        --debug)
            CONFIG="debug"
            ;;
        --universal)
            CONFIG="release"
            UNIVERSAL=1
            ;;
        --rebuild-core)
            REBUILD_CORE=1
            ;;
        -o|--output)
            if [ $# -lt 2 ]; then
                echo "error: $1 requires a path argument" >&2
                exit 1
            fi
            shift
            case "$1" in
                /*) OUTPUT_PATH="$1" ;;
                *)  OUTPUT_PATH="$CALLER_PWD/$1" ;;
            esac
            ;;
        --sign)
            if [ $# -lt 2 ]; then
                echo "error: --sign requires an identity argument" >&2
                exit 1
            fi
            shift
            SIGN=1
            SIGN_IDENTITY="$1"
            ;;
        --no-sign)
            SIGN=0
            ;;
        --open)
            OPEN_APP=1
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "error: unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
    shift
done

XCFRAMEWORK_PATH="$ROOT_DIR/swift/KairoKit/Artifacts/KairoCore.xcframework"
BINDINGS_PATH="$ROOT_DIR/swift/KairoKit/Sources/KairoCoreBindings/kairo_core.swift"
APP_PACKAGE_DIR="$ROOT_DIR/swift/KairoApp"

NEED_CORE_BUILD="$REBUILD_CORE"
if [ ! -d "$XCFRAMEWORK_PATH" ] || [ ! -f "$BINDINGS_PATH" ]; then
    NEED_CORE_BUILD=1
elif [ "$UNIVERSAL" -eq 1 ] && [ ! -d "$XCFRAMEWORK_PATH/macos-arm64_x86_64" ]; then
    NEED_CORE_BUILD=1
fi

if [ "$NEED_CORE_BUILD" -eq 1 ]; then
    if [ "$UNIVERSAL" -eq 1 ]; then
        echo "==> Building KairoCore.xcframework (universal)"
        "$ROOT_DIR/scripts/build-core.sh" --universal
    elif [ "$CONFIG" = "release" ]; then
        echo "==> Building KairoCore.xcframework (release)"
        "$ROOT_DIR/scripts/build-core.sh" --release
    else
        echo "==> Building KairoCore.xcframework (debug)"
        "$ROOT_DIR/scripts/build-core.sh" --debug
    fi
fi

if [ "$UNIVERSAL" -eq 1 ]; then
    echo "==> Building $EXECUTABLE_NAME (universal: arm64 + x86_64, $CONFIG)"
    swift build \
        --package-path "$APP_PACKAGE_DIR" \
        -c "$CONFIG" \
        --arch arm64 --arch x86_64 \
        --product "$EXECUTABLE_NAME"
    BIN_DIR="$(swift build \
        --package-path "$APP_PACKAGE_DIR" \
        -c "$CONFIG" \
        --arch arm64 --arch x86_64 \
        --show-bin-path)"
else
    HOST_ARCH="$(uname -m)"
    echo "==> Building $EXECUTABLE_NAME ($HOST_ARCH, $CONFIG)"
    swift build \
        --package-path "$APP_PACKAGE_DIR" \
        -c "$CONFIG" \
        --product "$EXECUTABLE_NAME"
    BIN_DIR="$(swift build \
        --package-path "$APP_PACKAGE_DIR" \
        -c "$CONFIG" \
        --show-bin-path)"
fi

EXECUTABLE_BIN="$BIN_DIR/$EXECUTABLE_NAME"
if [ ! -x "$EXECUTABLE_BIN" ]; then
    echo "error: built executable not found at $EXECUTABLE_BIN" >&2
    exit 1
fi

echo "==> Packaging $OUTPUT_PATH"
mkdir -p "$(dirname "$OUTPUT_PATH")"
rm -rf "$OUTPUT_PATH"

APP_CONTENTS="$OUTPUT_PATH/Contents"
APP_MACOS="$APP_CONTENTS/MacOS"
APP_RESOURCES="$APP_CONTENTS/Resources"
mkdir -p "$APP_MACOS" "$APP_RESOURCES"

cp "$EXECUTABLE_BIN" "$APP_MACOS/$EXECUTABLE_NAME"
chmod +x "$APP_MACOS/$EXECUTABLE_NAME"

# Copy SwiftPM resource bundles (e.g. KairoApp_KairoDesignSystem.bundle)
shopt -s nullglob
for bundle in "$BIN_DIR"/*.bundle; do
    if [ -d "$bundle" ]; then
        cp -R "$bundle" "$APP_RESOURCES/"
    fi
done
shopt -u nullglob

# Copy optional AppIcon.icns if present
ICON_PLIST_ENTRY=""
for candidate in \
    "$APP_PACKAGE_DIR/Resources/AppIcon.icns" \
    "$APP_PACKAGE_DIR/Sources/KairoApp/Resources/AppIcon.icns"; do
    if [ -f "$candidate" ]; then
        cp "$candidate" "$APP_RESOURCES/AppIcon.icns"
        ICON_PLIST_ENTRY="    <key>CFBundleIconFile</key>
    <string>AppIcon</string>"
        break
    fi
done

printf 'APPL????' > "$APP_CONTENTS/PkgInfo"

cat > "$APP_CONTENTS/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleExecutable</key>
    <string>${EXECUTABLE_NAME}</string>
${ICON_PLIST_ENTRY}
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${APP_VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${BUILD_NUMBER}</string>
    <key>CFBundleDocumentTypes</key>
    <array>
        <dict>
            <key>CFBundleTypeExtensions</key>
            <array>
                <string>kairo</string>
                <string>glide</string>
            </array>
            <key>CFBundleTypeName</key>
            <string>Kairo Recording Project</string>
            <key>CFBundleTypeRole</key>
            <string>Editor</string>
            <key>LSHandlerRank</key>
            <string>Owner</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>com.kairo.project</string>
            </array>
            <key>LSTypeIsPackage</key>
            <true/>
        </dict>
    </array>
    <key>UTExportedTypeDeclarations</key>
    <array>
        <dict>
            <key>UTTypeConformsTo</key>
            <array>
                <string>com.apple.package</string>
            </array>
            <key>UTTypeDescription</key>
            <string>Kairo Recording Project</string>
            <key>UTTypeIdentifier</key>
            <string>com.kairo.project</string>
            <key>UTTypeTagSpecification</key>
            <dict>
                <key>public.filename-extension</key>
                <array>
                    <string>kairo</string>
                    <string>glide</string>
                </array>
            </dict>
        </dict>
    </array>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.video</string>
    <key>LSMinimumSystemVersion</key>
    <string>${MIN_MACOS}</string>
    <key>NSAudioCaptureUsageDescription</key>
    <string>Kairo captures system audio to include it in your screen recordings.</string>
    <key>NSCameraUsageDescription</key>
    <string>Kairo uses your camera to capture webcam overlays during screen recordings.</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSMicrophoneUsageDescription</key>
    <string>Kairo uses your microphone to record voiceover audio alongside screen recordings.</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>NSScreenCaptureUsageDescription</key>
    <string>Kairo requires screen recording access to capture your display, windows, and system audio.</string>
    <key>NSSpeechRecognitionUsageDescription</key>
    <string>Kairo uses speech recognition to generate captions for your recordings.</string>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
</dict>
</plist>
EOF

plutil -lint "$APP_CONTENTS/Info.plist" >/dev/null
find "$OUTPUT_PATH" -name '.DS_Store' -delete

if [ "$SIGN" -eq 1 ]; then
    if [ -z "$SIGN_IDENTITY" ]; then
        SIGN_IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Apple Development|Developer ID Application/ {print $2; exit}' || true)"
    fi
    if [ -z "$SIGN_IDENTITY" ]; then
        SIGN_IDENTITY="-"
    fi

    ENTITLEMENTS_PATH="$ROOT_DIR/support/entitlements.plist"
    if [ "$SIGN_IDENTITY" = "-" ]; then
        echo "==> Signing $OUTPUT_PATH (ad-hoc with stable requirement for $BUNDLE_ID)"
        codesign --force --sign - --identifier "$BUNDLE_ID" \
            -r="designated => identifier \"$BUNDLE_ID\"" "$OUTPUT_PATH"
    else
        echo "==> Signing $OUTPUT_PATH (identity: $SIGN_IDENTITY)"
        if [ -f "$ENTITLEMENTS_PATH" ]; then
            codesign --force --sign "$SIGN_IDENTITY" --identifier "$BUNDLE_ID" \
                --entitlements "$ENTITLEMENTS_PATH" "$OUTPUT_PATH"
        else
            codesign --force --sign "$SIGN_IDENTITY" --identifier "$BUNDLE_ID" "$OUTPUT_PATH"
        fi
    fi
    codesign --verify --deep --strict "$OUTPUT_PATH"
fi

echo "==> Ready: $OUTPUT_PATH"

if [ "$OPEN_APP" -eq 1 ]; then
    if pgrep -x "$EXECUTABLE_NAME" >/dev/null 2>&1; then
        echo "==> Closing running $APP_NAME instance"
        osascript -e "tell application id \"$BUNDLE_ID\" to quit" >/dev/null 2>&1 || true
        pkill -TERM -x "$EXECUTABLE_NAME" >/dev/null 2>&1 || true
        for _ in $(seq 1 30); do
            if ! pgrep -x "$EXECUTABLE_NAME" >/dev/null 2>&1; then
                break
            fi
            sleep 0.1
        done
        if pgrep -x "$EXECUTABLE_NAME" >/dev/null 2>&1; then
            pkill -KILL -x "$EXECUTABLE_NAME" >/dev/null 2>&1 || true
            sleep 0.1
        fi
    fi
    echo "==> Opening $OUTPUT_PATH"
    open "$OUTPUT_PATH"
fi
