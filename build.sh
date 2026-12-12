#!/usr/bin/env bash
# Build `swift/KairoApp` and package it as a standalone macOS `kairo.app` bundle.
#
# Usage:
#   ./build.sh                       # fast incremental debug host-arch build -> dist/kairo.app
#   ./build.sh --release             # optimized release host-arch build -> dist/kairo.app
#   ./build.sh --debug               # debug host-arch build -> dist/kairo.app (default)
#   ./build.sh --universal           # universal (arm64 + x86_64) release build
#   ./build.sh --rebuild-core        # also rebuild KairoCore.xcframework first
#   ./build.sh -o ./kairo.app        # write app bundle to a custom path
#   ./build.sh --sign "Developer ID Application: ..."
#   ./build.sh --no-sign             # skip codesign step
#   ./build.sh --open                # open the resulting kairo.app after building
set -euo pipefail

BUILD_START_SECS=$SECONDS
CALLER_PWD="$(pwd)"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -f "$ROOT_DIR/scripts/env.sh" ]; then
    # shellcheck disable=SC1091
    . "$ROOT_DIR/scripts/env.sh"
fi

CONFIG="debug"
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
SPARKLE_FEED_URL="${SPARKLE_FEED_URL:-https://github.com/Assim-Genshi/Kairo/releases/latest/download/appcast.xml}"
SPARKLE_PUBLIC_ED_KEY="${SPARKLE_PUBLIC_ED_KEY:-}"

usage() {
    cat <<'EOF'
Usage: ./build.sh [options]

Options:
  --debug             Build Swift app in incremental debug configuration (default)
  --release           Build Swift app in optimized release configuration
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

# Cap parallel Swift compiler jobs to physical cores and available RAM (~4 GB per
# swift-frontend batch) to prevent macOS swap thrashing on 8 GB / dual-core Macs.
PHYSICAL_CORES="$(sysctl -n hw.physicalcpu 2>/dev/null || echo 2)"
RAM_BYTES="$(sysctl -n hw.memsize 2>/dev/null || echo 8589934592)"
RAM_GB=$((RAM_BYTES / 1073741824))
RAM_JOBS=$((RAM_GB / 4))
[ "$RAM_JOBS" -lt 1 ] && RAM_JOBS=1
JOBS="$PHYSICAL_CORES"
[ "$RAM_JOBS" -lt "$JOBS" ] && JOBS="$RAM_JOBS"

# Dedicated scratch dir keeps `build.sh` isolated from `swift test` / SourceKit-LSP
# (avoiding `.build` lock waits and compiler-flag cache invalidation ping-pong).
SWIFT_BUILD_DIR="${SWIFT_BUILD_DIR:-$HOME/.cache/swift-build/kairo}"
SWIFT_BUILD_ARGS=(
    --package-path "$APP_PACKAGE_DIR"
    --scratch-path "$SWIFT_BUILD_DIR"
    -c "$CONFIG"
    -j "$JOBS"
    --disable-index-store
    -debug-info-format none
    -Xswiftc -DKAIRO_SKIP_PREVIEWS
    -Xlinker -rpath -Xlinker @executable_path/../Frameworks
)
if [ "$CONFIG" = "release" ]; then
    # Parallelize Whole Module Optimization codegen across all cores.
    SWIFT_BUILD_ARGS+=(-Xswiftc -num-threads -Xswiftc "$JOBS")
fi

if [ "$UNIVERSAL" -eq 1 ]; then
    echo "==> Building $EXECUTABLE_NAME (universal: arm64 + x86_64, $CONFIG)"
    SWIFT_BUILD_ARGS+=(--arch arm64 --arch x86_64)
    swift build "${SWIFT_BUILD_ARGS[@]}" --product "$EXECUTABLE_NAME"
    BIN_DIR="$SWIFT_BUILD_DIR/apple/Products/$CONFIG"
    if [ ! -x "$BIN_DIR/$EXECUTABLE_NAME" ]; then
        BIN_DIR="$(swift build "${SWIFT_BUILD_ARGS[@]}" --show-bin-path)"
    fi
else
    HOST_ARCH="$(uname -m)"
    echo "==> Building $EXECUTABLE_NAME ($HOST_ARCH, $CONFIG)"
    swift build "${SWIFT_BUILD_ARGS[@]}" --product "$EXECUTABLE_NAME"
    BIN_DIR="$SWIFT_BUILD_DIR/$CONFIG"
    if [ ! -x "$BIN_DIR/$EXECUTABLE_NAME" ]; then
        BIN_DIR="$(swift build "${SWIFT_BUILD_ARGS[@]}" --show-bin-path)"
    fi
fi

EXECUTABLE_BIN="$BIN_DIR/$EXECUTABLE_NAME"
if [ ! -x "$EXECUTABLE_BIN" ]; then
    echo "error: built executable not found at $EXECUTABLE_BIN" >&2
    exit 1
fi

echo "==> Packaging $OUTPUT_PATH"
mkdir -p "$(dirname "$OUTPUT_PATH")"
if [ "$CONFIG" = "release" ] || [ "$UNIVERSAL" -eq 1 ]; then
    rm -rf "$OUTPUT_PATH"
fi

APP_CONTENTS="$OUTPUT_PATH/Contents"
APP_MACOS="$APP_CONTENTS/MacOS"
APP_FRAMEWORKS="$APP_CONTENTS/Frameworks"
APP_RESOURCES="$APP_CONTENTS/Resources"
mkdir -p "$APP_MACOS" "$APP_FRAMEWORKS" "$APP_RESOURCES"

cp -f "$EXECUTABLE_BIN" "$APP_MACOS/$EXECUTABLE_NAME"
chmod +x "$APP_MACOS/$EXECUTABLE_NAME"

# Embed dynamic frameworks (e.g. kairo_coreFFI.framework, Sparkle.framework) incrementally.
sync_framework() {
    local src="$1"
    local dst="$2"
    if command -v rsync >/dev/null 2>&1; then
        rsync -a --delete "$src/" "$dst/"
    else
        rm -rf "$dst"
        cp -R "$src" "$dst"
    fi
}

shopt -s nullglob
for fw in "$BIN_DIR"/*.framework; do
    if [ -d "$fw" ]; then
        fw_name="$(basename "$fw")"
        sync_framework "$fw" "$APP_FRAMEWORKS/$fw_name"
    fi
done
if [ ! -d "$APP_FRAMEWORKS/kairo_coreFFI.framework" ]; then
    # Fallback: copy directly from the matching XCFramework slice if SwiftPM didn't stage it in BIN_DIR.
    for fw in "$XCFRAMEWORK_PATH"/macos-*/*.framework; do
        if [ -d "$fw" ]; then
            fw_name="$(basename "$fw")"
            sync_framework "$fw" "$APP_FRAMEWORKS/$fw_name"
            break
        fi
    done
fi
if [ ! -d "$APP_FRAMEWORKS/Sparkle.framework" ] && [ -d "$SWIFT_BUILD_DIR/artifacts" ]; then
    SPARKLE_FW="$(find "$SWIFT_BUILD_DIR/artifacts" -type d -path '*/Sparkle.xcframework/macos-*/Sparkle.framework' -print -quit 2>/dev/null || true)"
    if [ -n "$SPARKLE_FW" ] && [ -d "$SPARKLE_FW" ]; then
        sync_framework "$SPARKLE_FW" "$APP_FRAMEWORKS/Sparkle.framework"
    fi
fi
shopt -u nullglob

if [ ! -d "$APP_FRAMEWORKS/Sparkle.framework" ]; then
    echo "error: Sparkle.framework not found after SwiftPM build" >&2
    exit 1
fi

# Sync SwiftPM resource bundles incrementally (e.g. KairoApp_KairoDesignSystem.bundle)
shopt -s nullglob
for bundle in "$BIN_DIR"/*.bundle; do
    if [ -d "$bundle" ]; then
        bundle_name="$(basename "$bundle")"
        if command -v rsync >/dev/null 2>&1; then
            rsync -a --delete "$bundle/" "$APP_RESOURCES/$bundle_name/"
        else
            rm -rf "$APP_RESOURCES/$bundle_name"
            cp -R "$bundle" "$APP_RESOURCES/"
        fi
    fi
done
# Remove stale bundles no longer produced by SwiftPM
for existing_bundle in "$APP_RESOURCES"/*.bundle; do
    bundle_name="$(basename "$existing_bundle")"
    if [ ! -d "$BIN_DIR/$bundle_name" ]; then
        rm -rf "$existing_bundle"
    fi
done
shopt -u nullglob

# Copy AppIcon.icns (defaulting to the light gradient icon in KairoDesignSystem)
ICON_PLIST_ENTRY=""
ICON_UPDATED=0
for candidate in \
    "$APP_PACKAGE_DIR/Resources/AppIcon.icns" \
    "$APP_PACKAGE_DIR/Sources/KairoApp/Resources/AppIcon.icns" \
    "$APP_PACKAGE_DIR/Sources/KairoDesignSystem/Resources/Assets/icons/light.icns"; do
    if [ -f "$candidate" ]; then
        if [ ! -f "$APP_RESOURCES/AppIcon.icns" ] || ! cmp -s "$candidate" "$APP_RESOURCES/AppIcon.icns"; then
            cp -f "$candidate" "$APP_RESOURCES/AppIcon.icns"
            ICON_UPDATED=1
        fi
        ICON_PLIST_ENTRY="    <key>CFBundleIconFile</key>
    <string>AppIcon</string>"
        break
    fi
done

if [ ! -f "$APP_CONTENTS/PkgInfo" ]; then
    printf 'APPL????' > "$APP_CONTENTS/PkgInfo"
fi

SPARKLE_PLIST_ENTRIES="    <key>SUEnableAutomaticChecks</key>
    <true/>"
if [ -n "$SPARKLE_FEED_URL" ]; then
    SPARKLE_PLIST_ENTRIES="${SPARKLE_PLIST_ENTRIES}
    <key>SUFeedURL</key>
    <string>${SPARKLE_FEED_URL}</string>"
fi
if [ -n "$SPARKLE_PUBLIC_ED_KEY" ]; then
    SPARKLE_PLIST_ENTRIES="${SPARKLE_PLIST_ENTRIES}
    <key>SUPublicEDKey</key>
    <string>${SPARKLE_PUBLIC_ED_KEY}</string>"
fi

PLIST_TMP="$APP_CONTENTS/Info.plist.tmp"
cat > "$PLIST_TMP" <<EOF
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
        <dict>
            <key>CFBundleTypeExtensions</key>
            <array>
                <string>glide</string>
            </array>
            <key>CFBundleTypeName</key>
            <string>Glide Recording Project</string>
            <key>CFBundleTypeRole</key>
            <string>Editor</string>
            <key>LSHandlerRank</key>
            <string>Alternate</string>
            <key>LSItemContentTypes</key>
            <array>
                <string>com.heyfabrika.glide.project</string>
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
                </array>
            </dict>
        </dict>
    </array>
    <key>UTImportedTypeDeclarations</key>
    <array>
        <dict>
            <key>UTTypeConformsTo</key>
            <array>
                <string>com.apple.package</string>
            </array>
            <key>UTTypeDescription</key>
            <string>Glide Recording Project</string>
            <key>UTTypeIdentifier</key>
            <string>com.heyfabrika.glide.project</string>
            <key>UTTypeTagSpecification</key>
            <dict>
                <key>public.filename-extension</key>
                <array>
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
${SPARKLE_PLIST_ENTRIES}
</dict>
</plist>
EOF

if [ ! -f "$APP_CONTENTS/Info.plist" ] || ! cmp -s "$PLIST_TMP" "$APP_CONTENTS/Info.plist"; then
    mv -f "$PLIST_TMP" "$APP_CONTENTS/Info.plist"
    plutil -lint "$APP_CONTENTS/Info.plist" >/dev/null
    ICON_UPDATED=1
else
    rm -f "$PLIST_TMP"
fi
if [ "$ICON_UPDATED" -eq 1 ]; then
    touch "$OUTPUT_PATH"
fi
find "$OUTPUT_PATH" -name '.DS_Store' -delete

if [ "$SIGN" -eq 1 ]; then
    if [ -z "$SIGN_IDENTITY" ]; then
        SIGN_IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Apple Development|Developer ID Application/ {print $2; exit}' || true)"
    fi
    if [ -z "$SIGN_IDENTITY" ]; then
        SIGN_IDENTITY="-"
    fi

    ENTITLEMENTS_PATH="$ROOT_DIR/support/entitlements.plist"
    SIGN_EXTRA_FLAGS=()
    if [ "$SIGN_IDENTITY" != "-" ]; then
        case "$SIGN_IDENTITY" in
            "Developer ID Application"*)
                SIGN_EXTRA_FLAGS=(--options runtime --timestamp)
                ;;
            *)
                SIGN_EXTRA_FLAGS=(--options runtime)
                ;;
        esac
    fi

    sign_sparkle_framework() {
        local fw="$1"
        local versions_dir="$fw/Versions/B"
        local item=""
        for item in \
            "$versions_dir/XPCServices/Installer.xpc" \
            "$versions_dir/XPCServices/Downloader.xpc" \
            "$versions_dir/Autoupdate" \
            "$versions_dir/Updater.app"; do
            if [ -e "$item" ]; then
                if [ "$(basename "$item")" = "Downloader.xpc" ]; then
                    codesign --force --sign "$SIGN_IDENTITY" \
                        ${SIGN_EXTRA_FLAGS[@]+"${SIGN_EXTRA_FLAGS[@]}"} \
                        --preserve-metadata=entitlements "$item"
                else
                    codesign --force --sign "$SIGN_IDENTITY" \
                        ${SIGN_EXTRA_FLAGS[@]+"${SIGN_EXTRA_FLAGS[@]}"} \
                        "$item"
                fi
            fi
        done
        codesign --force --sign "$SIGN_IDENTITY" \
            ${SIGN_EXTRA_FLAGS[@]+"${SIGN_EXTRA_FLAGS[@]}"} \
            "$fw"
    }

    # Sign embedded dynamic frameworks first (nested Apple codesign order).
    shopt -s nullglob
    for fw in "$APP_FRAMEWORKS"/*.framework; do
        if [ -d "$fw" ]; then
            if [ "$(basename "$fw")" = "Sparkle.framework" ]; then
                sign_sparkle_framework "$fw"
            else
                codesign --force --sign "$SIGN_IDENTITY" \
                    ${SIGN_EXTRA_FLAGS[@]+"${SIGN_EXTRA_FLAGS[@]}"} \
                    "$fw"
            fi
        fi
    done
    shopt -u nullglob

    if [ "$SIGN_IDENTITY" = "-" ]; then
        echo "==> Signing $OUTPUT_PATH (ad-hoc with stable requirement for $BUNDLE_ID)"
        codesign --force --sign - --identifier "$BUNDLE_ID" \
            -r="designated => identifier \"$BUNDLE_ID\"" "$OUTPUT_PATH"
    else
        echo "==> Signing $OUTPUT_PATH (identity: $SIGN_IDENTITY)"
        if [ -f "$ENTITLEMENTS_PATH" ]; then
            codesign --force --sign "$SIGN_IDENTITY" --identifier "$BUNDLE_ID" \
                ${SIGN_EXTRA_FLAGS[@]+"${SIGN_EXTRA_FLAGS[@]}"} \
                --entitlements "$ENTITLEMENTS_PATH" "$OUTPUT_PATH"
        else
            codesign --force --sign "$SIGN_IDENTITY" --identifier "$BUNDLE_ID" \
                ${SIGN_EXTRA_FLAGS[@]+"${SIGN_EXTRA_FLAGS[@]}"} \
                "$OUTPUT_PATH"
        fi
    fi
    if [ "$CONFIG" = "release" ] || [ "$UNIVERSAL" -eq 1 ]; then
        codesign --verify --deep --strict "$OUTPUT_PATH"
    fi
fi

ELAPSED_SECS=$((SECONDS - BUILD_START_SECS))
echo "==> Ready: $OUTPUT_PATH (${ELAPSED_SECS}s)"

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
