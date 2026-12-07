#!/usr/bin/env bash
# Bake only the Kubai Line icons declared in `KairoIcon.swift` into local
# high-DPI template PNG assets under `KairoDesignSystem/Resources/Icons/`.
#
# Usage:
#   ./scripts/sync-icons.sh
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [ -f "$ROOT_DIR/scripts/env.sh" ]; then
    # shellcheck disable=SC1091
    . "$ROOT_DIR/scripts/env.sh"
fi

PHYSICAL_CORES="$(sysctl -n hw.physicalcpu 2>/dev/null || echo 2)"
RAM_BYTES="$(sysctl -n hw.memsize 2>/dev/null || echo 8589934592)"
RAM_GB=$((RAM_BYTES / 1073741824))
RAM_JOBS=$((RAM_GB / 4))
[ "$RAM_JOBS" -lt 1 ] && RAM_JOBS=1
JOBS="$PHYSICAL_CORES"
[ "$RAM_JOBS" -lt "$JOBS" ] && JOBS="$RAM_JOBS"

ICON_BAKE_BUILD_DIR="${ICON_BAKE_BUILD_DIR:-$HOME/.cache/swift-build/kairo-icon-bake}"
SOURCE_FILE="$ROOT_DIR/swift/KairoApp/Sources/KairoDesignSystem/Icons/KairoIcon.swift"
OUTPUT_DIR="$ROOT_DIR/swift/KairoApp/Sources/KairoDesignSystem/Resources/Icons"

echo "==> Syncing baked Kubai icons from $SOURCE_FILE"
swift run \
    --package-path "$ROOT_DIR/tools/icon-bake" \
    --scratch-path "$ICON_BAKE_BUILD_DIR" \
    -c release \
    -j "$JOBS" \
    --disable-index-store \
    icon-bake \
    --source "$SOURCE_FILE" \
    --output "$OUTPUT_DIR"
