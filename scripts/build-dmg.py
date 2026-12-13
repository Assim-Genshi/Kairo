#!/usr/bin/env python3
"""Build a Retina macOS .dmg installer for Kairo from an existing .app bundle."""

from __future__ import annotations

import argparse
import math
import os
import plistlib
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

TITLEBAR_HEIGHT_PT = 28
DEFAULT_APP_POS = (152, 177)
DEFAULT_APPLICATIONS_POS = (479, 177)
DEFAULT_ICON_SIZE = 104
DEFAULT_TEXT_SIZE = 13


def run(
    cmd: list[str],
    *,
    capture_output: bool = False,
    check: bool = True,
) -> subprocess.CompletedProcess[bytes]:
    """Run a subprocess command cleanly with optional output capture."""
    return subprocess.run(cmd, check=check, capture_output=capture_output)


def parse_point(raw: str) -> tuple[int, int]:
    """Parse an 'x,y' coordinate string into an integer tuple."""
    parts = [part.strip() for part in raw.split(",")]
    if len(parts) != 2:
        raise argparse.ArgumentTypeError(f"Expected 'x,y' point, got: {raw!r}")
    try:
        return int(parts[0]), int(parts[1])
    except ValueError as exc:
        raise argparse.ArgumentTypeError(f"Invalid integer coordinate in {raw!r}") from exc


def read_app_version(app_path: Path) -> str:
    """Read CFBundleShortVersionString from the .app bundle Info.plist."""
    plist_path = app_path / "Contents" / "Info.plist"
    if plist_path.is_file():
        with plist_path.open("rb") as handle:
            info = plistlib.load(handle)
        version = info.get("CFBundleShortVersionString")
        if isinstance(version, str) and version.strip():
            return version.strip()
    return "0.1.0"


def resolve_volume_icon(app_path: Path, repo_root: Path, override: Path | None) -> Path | None:
    """Resolve the .icns icon used for the mounted DMG volume badge and DMG file."""
    candidates = [
        override,
        repo_root / "tools" / "Kairo_External_Disk.icns",
        app_path / "Contents" / "Resources" / "AppIcon.icns",
        repo_root / "swift/KairoApp/Sources/KairoDesignSystem/Resources/Assets/icons/dark.icns",
    ]
    for candidate in candidates:
        if candidate is not None and candidate.is_file():
            return candidate
    return None


def apply_file_icon(target_path: Path, icon_path: Path) -> None:
    """Apply a custom Finder icon to the generated .dmg file itself."""
    try:
        import AppKit  # type: ignore[import-not-found]
    except ImportError:
        return

    image = AppKit.NSImage.alloc().initWithContentsOfFile_(str(icon_path))
    if image is None:
        return
    AppKit.NSWorkspace.sharedWorkspace().setIcon_forFile_options_(image, str(target_path), 0)


def image_pixel_size(path: Path) -> tuple[int, int]:
    """Return (width, height) in pixels for an image file."""
    try:
        from PIL import Image  # type: ignore[import-not-found]

        with Image.open(path) as img:
            return img.size
    except ImportError:
        out = run(
            ["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(path)],
            capture_output=True,
        ).stdout.decode("utf-8", errors="replace")
        width = height = 0
        for line in out.splitlines():
            if "pixelWidth:" in line:
                width = int(line.split(":", 1)[1].strip())
            elif "pixelHeight:" in line:
                height = int(line.split(":", 1)[1].strip())
        if width <= 0 or height <= 0:
            raise RuntimeError(f"Could not determine pixel dimensions of {path}")
        return width, height


def build_hidpi_background_tiff(src_png: Path, work_dir: Path, out_tiff: Path) -> tuple[int, int]:
    """Generate a combined @1x/@2x HiDPI TIFF background and return logical (w, h) points."""
    px_w, px_h = image_pixel_size(src_png)
    # tiffutil requires @2x dimensions to be an exact 2x multiple of @1x.
    pt_w = max(1, px_w // 2)
    pt_h = max(1, px_h // 2)
    px_2x_w = pt_w * 2
    px_2x_h = pt_h * 2

    png_1x = work_dir / "background.png"
    png_2x = work_dir / "background@2x.png"

    try:
        from PIL import Image  # type: ignore[import-not-found]

        with Image.open(src_png) as img:
            rgba = img.convert("RGBA")
            if rgba.size != (px_2x_w, px_2x_h):
                rgba = rgba.crop((0, 0, px_2x_w, px_2x_h))
            resized_1x = rgba.resize((pt_w, pt_h), Image.Resampling.LANCZOS)
            resized_1x.save(png_1x, format="PNG", dpi=(72, 72))
            rgba.save(png_2x, format="PNG", dpi=(144, 144))
    except ImportError:
        shutil.copy2(src_png, png_2x)
        if (px_w, px_h) != (px_2x_w, px_2x_h):
            run(["sips", "-c", str(px_2x_h), str(px_2x_w), str(png_2x)], capture_output=True)
        shutil.copy2(png_2x, png_1x)
        run(["sips", "-z", str(pt_h), str(pt_w), str(png_1x), "--out", str(png_1x)], capture_output=True)
        run(["sips", "-s", "dpiWidth", "72", "-s", "dpiHeight", "72", str(png_1x)], capture_output=True)
        run(["sips", "-s", "dpiWidth", "144", "-s", "dpiHeight", "144", str(png_2x)], capture_output=True)

    run(["/usr/bin/tiffutil", "-cathidpicheck", str(png_1x), str(png_2x), "-out", str(out_tiff)])
    return pt_w, pt_h


def directory_size_bytes(root: Path) -> int:
    """Measure directory byte size without traversing symlinks."""
    total = 0
    for current, dirs, files in os.walk(root, followlinks=False):
        current_path = Path(current)
        for name in files + dirs:
            try:
                total += os.lstat(current_path / name).st_size
            except OSError:
                pass
    return total


def attach_readwrite_dmg(dmg_path: Path) -> tuple[str, Path]:
    """Attach a read-write DMG without Finder auto-open and return (device, mount_point)."""
    proc = run(
        ["/usr/bin/hdiutil", "attach", "-readwrite", "-noverify", "-noautoopen", "-plist", str(dmg_path)],
        capture_output=True,
    )
    info = plistlib.loads(proc.stdout)
    for entity in info.get("system-entities", []):
        mount = entity.get("mount-point")
        device = entity.get("dev-entry")
        if mount and device:
            return str(device), Path(mount)
    raise RuntimeError(f"Failed to locate mounted volume in hdiutil output for {dmg_path}")


def detach_device(device: str) -> None:
    """Detach a mounted DMG device cleanly, retrying briefly if Finder is flushing."""
    for attempt in range(6):
        proc = run(["/usr/bin/hdiutil", "detach", device], capture_output=True, check=False)
        if proc.returncode == 0:
            return
        time.sleep(0.8 + attempt * 0.4)
    run(["/usr/bin/hdiutil", "detach", "-force", device])


def configure_finder_window(
    mount_point: Path,
    *,
    app_name: str,
    window_size: tuple[int, int],
    app_pos: tuple[int, int],
    applications_pos: tuple[int, int],
    icon_size: int,
    text_size: int,
    volume_icon: Path | None,
) -> None:
    """Apply Finder view options, background TIFF, icon positions, and volume icon flags."""
    if os.path.exists("/usr/bin/SetFile"):
        bg_dir = mount_point / ".background"
        if bg_dir.exists():
            run(["/usr/bin/SetFile", "-a", "V", str(bg_dir)], check=False)

    disk_name = mount_point.name
    width_pt, height_pt = window_size
    left, top = 160, 120
    right = left + width_pt
    bottom = top + height_pt + TITLEBAR_HEIGHT_PT

    applescript = f'''
tell application "Finder"
    tell disk "{disk_name}"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set pathbar visible of container window to false
        set sidebar width of container window to 0
        set bounds of container window to {{{left}, {top}, {right}, {bottom}}}
        set viewOptions to the icon view options of container window
        set arrangement of viewOptions to not arranged
        set icon size of viewOptions to {icon_size}
        set text size of viewOptions to {text_size}
        set background picture of viewOptions to file ".background:background.tiff"
        set position of item "{app_name}" to {{{app_pos[0]}, {app_pos[1]}}}
        set position of item "Applications" to {{{applications_pos[0]}, {applications_pos[1]}}}
        update without registering applications
        delay 2
        close
    end tell
end tell
'''
    run(["/usr/bin/osascript", "-e", applescript])

    # Copy .VolumeIcon.icns after Finder closes so Finder's update pass cannot remove it.
    if volume_icon is not None:
        vol_icon = mount_point / ".VolumeIcon.icns"
        shutil.copyfile(volume_icon, vol_icon)
        if os.path.exists("/usr/bin/SetFile"):
            run(["/usr/bin/SetFile", "-c", "icnC", str(vol_icon)], check=False)
            run(["/usr/bin/SetFile", "-a", "V", str(vol_icon)], check=False)
            run(["/usr/bin/SetFile", "-a", "C", str(mount_point)], check=False)


def build_dmg(args: argparse.Namespace) -> Path:
    """Create the styled read-only UDZO DMG and return its final output path."""
    repo_root = Path(__file__).resolve().parent.parent
    app_path = args.app.resolve()
    background_path = args.background.resolve()

    if not app_path.is_dir():
        raise FileNotFoundError(f"App bundle not found: {app_path}")
    if not background_path.is_file():
        raise FileNotFoundError(f"Background image not found: {background_path}")

    version = read_app_version(app_path)
    output_path = (args.output or (repo_root / "dist" / f"Kairo-{version}.dmg")).resolve()
    output_path.parent.mkdir(parents=True, exist_ok=True)
    volume_icon = resolve_volume_icon(app_path, repo_root, args.volume_icon.resolve() if args.volume_icon else None)

    with tempfile.TemporaryDirectory(prefix="kairo-dmg-") as tmp_str:
        tmp_dir = Path(tmp_str)
        staging_dir = tmp_dir / "staging"
        bg_dir = staging_dir / ".background"
        bg_dir.mkdir(parents=True, exist_ok=True)

        print(f"==> Preparing HiDPI background from {background_path.name}")
        window_size = build_hidpi_background_tiff(
            background_path,
            tmp_dir,
            bg_dir / "background.tiff",
        )
        print(f"    Window canvas: {window_size[0]}x{window_size[1]} pt")

        staged_app = staging_dir / args.app_name
        print(f"==> Staging {app_path.name} as {args.app_name}")
        run(["/usr/bin/ditto", str(app_path), str(staged_app)])
        os.symlink("/Applications", staging_dir / "Applications")

        icon_bytes = volume_icon.stat().st_size if volume_icon is not None else 0
        staging_mb = math.ceil((directory_size_bytes(staging_dir) + icon_bytes) / (1024 * 1024))
        rw_size_mb = max(64, math.ceil(staging_mb * 1.25) + 32)
        rw_dmg = tmp_dir / "temp-rw.dmg"

        print(f"==> Creating temporary read-write image ({rw_size_mb} MB)")
        run([
            "/usr/bin/hdiutil", "create",
            "-volname", args.volume_name,
            "-srcfolder", str(staging_dir),
            "-ov",
            "-format", "UDRW",
            "-fs", "HFS+",
            "-size", f"{rw_size_mb}m",
            str(rw_dmg),
        ])

        print("==> Styling Finder layout and icon positions")
        device, mount_point = attach_readwrite_dmg(rw_dmg)
        try:
            configure_finder_window(
                mount_point,
                app_name=args.app_name,
                window_size=window_size,
                app_pos=args.app_pos,
                applications_pos=args.applications_pos,
                icon_size=args.icon_size,
                text_size=args.text_size,
                volume_icon=volume_icon,
            )
            fsevents = mount_point / ".fseventsd"
            if fsevents.exists():
                shutil.rmtree(fsevents, ignore_errors=True)
            os.sync()
        finally:
            detach_device(device)

        if output_path.exists():
            output_path.unlink()

        print(f"==> Compressing final image -> {output_path}")
        run([
            "/usr/bin/hdiutil", "convert", str(rw_dmg),
            "-format", "UDZO",
            "-imagekey", "zlib-level=9",
            "-ov",
            "-o", str(output_path),
        ])

    if volume_icon is not None:
        apply_file_icon(output_path, volume_icon)

    if args.open:
        run(["/usr/bin/open", str(output_path)])

    return output_path


def parse_args(argv: list[str]) -> argparse.Namespace:
    """Parse CLI arguments for the DMG builder."""
    repo_root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(
        description="Package Kairo.app into a styled Retina macOS .dmg installer.",
    )
    parser.add_argument(
        "--app",
        type=Path,
        default=repo_root / "dist" / "kairo.app",
        help="Path to the compiled .app bundle (default: dist/kairo.app).",
    )
    parser.add_argument(
        "--app-name",
        default="Kairo.app",
        help="Display filename inside the DMG (default: Kairo.app).",
    )
    parser.add_argument(
        "--background",
        type=Path,
        default=repo_root / "tools" / "dmg-background.png",
        help="Path to the @2x DMG background PNG (default: tools/dmg-background.png).",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=None,
        help="Output .dmg file path (default: dist/Kairo-<version>.dmg).",
    )
    parser.add_argument(
        "--volume-name",
        default="Kairo",
        help="Mounted volume name (default: Kairo).",
    )
    parser.add_argument(
        "--volume-icon",
        type=Path,
        default=None,
        help="Optional .icns path for the DMG file and mounted volume icon (default: tools/Kairo_External_Disk.icns).",
    )
    parser.add_argument(
        "--icon-size",
        type=int,
        default=DEFAULT_ICON_SIZE,
        help=f"Finder icon size in points (default: {DEFAULT_ICON_SIZE}).",
    )
    parser.add_argument(
        "--text-size",
        type=int,
        default=DEFAULT_TEXT_SIZE,
        help=f"Finder icon label text size in points (default: {DEFAULT_TEXT_SIZE}).",
    )
    parser.add_argument(
        "--app-pos",
        type=parse_point,
        default=DEFAULT_APP_POS,
        help=f"Center coordinates 'x,y' in points for the app icon (default: {DEFAULT_APP_POS[0]},{DEFAULT_APP_POS[1]}).",
    )
    parser.add_argument(
        "--applications-pos",
        type=parse_point,
        default=DEFAULT_APPLICATIONS_POS,
        help=f"Center coordinates 'x,y' in points for Applications (default: {DEFAULT_APPLICATIONS_POS[0]},{DEFAULT_APPLICATIONS_POS[1]}).",
    )
    parser.add_argument(
        "--open",
        action="store_true",
        help="Mount and open the generated .dmg in Finder when finished.",
    )
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    try:
        output_path = build_dmg(parse_args(argv))
        size_mb = output_path.stat().st_size / (1024 * 1024)
        print(f"Done: {output_path} ({size_mb:.1f} MB)")
        return 0
    except subprocess.CalledProcessError as exc:
        print(f"Command failed ({exc.returncode}): {' '.join(exc.cmd)}", file=sys.stderr)
        return exc.returncode or 1
    except Exception as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
