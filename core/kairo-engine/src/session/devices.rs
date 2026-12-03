//! Capture device discovery, recent project scanning, and thumbnail rendering.

use std::io::Cursor;
use std::path::{Path, PathBuf};
use std::time::UNIX_EPOCH;

use anyhow::{Context, Result};
use image::codecs::jpeg::JpegEncoder;
use image::{ColorType, ImageFormat, RgbaImage};
use serde::{Deserialize, Serialize};

use crate::project::{self, Package};
use crate::render::Gpu;

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct DisplayEntry {
    pub id: u32,
    pub label: String,
    pub width_points: u32,
    pub height_points: u32,
    pub width_pixels: u32,
    pub height_pixels: u32,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct DeviceEntry {
    pub id: String,
    pub name: String,
}

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct WindowEntry {
    pub id: u32,
    pub label: String,
    pub width: f64,
    pub height: f64,
    pub display_width: f64,
    pub display_height: f64,
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
pub struct Devices {
    pub displays: Vec<DisplayEntry>,
    pub windows: Vec<WindowEntry>,
    pub cameras: Vec<DeviceEntry>,
    pub mics: Vec<DeviceEntry>,
    pub ios: Vec<DeviceEntry>,
}

impl Devices {
    pub fn load() -> Self {
        use crate::capture::{camera, screen};
        Devices {
            displays: screen::displays()
                .map(|ds| {
                    ds.iter()
                        .enumerate()
                        .map(|(i, d)| DisplayEntry {
                            id: d.id,
                            label: format!("Display {} — {}×{}", i + 1, d.points.0, d.points.1),
                            width_points: d.points.0 as u32,
                            height_points: d.points.1 as u32,
                            width_pixels: d.pixels.0 as u32,
                            height_pixels: d.pixels.1 as u32,
                        })
                        .collect()
                })
                .unwrap_or_default(),
            windows: screen::windows()
                .map(|ws| {
                    let me = std::process::id() as i32;
                    let ws: Vec<_> = ws
                        .into_iter()
                        .filter(|w| {
                            !w.app.is_empty()
                                && w.app != "Kairo"
                                && w.app != "Glide"
                                && unsafe { w.window.owningApplication().is_none_or(|a| a.processID() != me) }
                        })
                        .collect();
                    let displays = crate::capture::winsize::display_sizes(&ws);
                    ws.into_iter()
                        .zip(displays)
                        .map(|(w, display)| {
                            let label = if w.title.is_empty() { w.app.clone() } else { format!("{} — {}", w.app, w.title) };
                            WindowEntry {
                                id: w.id,
                                label,
                                width: w.size.0,
                                height: w.size.1,
                                display_width: display.0,
                                display_height: display.1,
                            }
                        })
                        .collect()
                })
                .unwrap_or_default(),
            cameras: camera::cameras().into_iter().map(|d| DeviceEntry { id: d.id, name: d.name }).collect(),
            mics: camera::microphones().into_iter().map(|d| DeviceEntry { id: d.id, name: d.name }).collect(),
            ios: camera::ios_devices().into_iter().map(|d| DeviceEntry { id: d.id, name: d.name }).collect(),
        }
    }
}

#[derive(Clone, Debug, Serialize, Deserialize)]
pub struct ProjectEntry {
    pub path: PathBuf,
    pub name: String,
    pub modified_epoch_ms: u64,
    pub duration_ms: f64,
}

pub fn scan_projects(dir: &Path) -> Vec<ProjectEntry> {
    let mut out = vec![];
    if let Ok(rd) = std::fs::read_dir(dir) {
        for e in rd.flatten() {
            let path = e.path();
            if !path.extension().and_then(|x| x.to_str()).is_some_and(project::is_package_extension) {
                continue;
            }
            let pkg = Package::new(&path);
            let Ok(meta) = project::read_json::<crate::project::recording::RecordingMeta>(&pkg.rec("meta.json")) else {
                continue;
            };
            let modified = std::fs::metadata(pkg.project_file())
                .or_else(|_| e.metadata())
                .and_then(|m| m.modified())
                .unwrap_or(UNIX_EPOCH);
            let modified_epoch_ms = modified.duration_since(UNIX_EPOCH).map_or(0, |d| d.as_millis() as u64);
            out.push(ProjectEntry { name: pkg.name(), path, modified_epoch_ms, duration_ms: meta.duration_ms });
        }
    }
    out.sort_by(|a, b| b.modified_epoch_ms.cmp(&a.modified_epoch_ms));
    out
}

/// Default max width (px) for stored low-quality project previews (`preview.jpg`).
pub const PREVIEW_MAX_WIDTH: u32 = 640;
/// JPEG quality for stored low-quality project previews (`preview.jpg`).
pub const PREVIEW_JPEG_QUALITY: u8 = 78;

/// Encode RGBA8 pixels as a compact RGB JPEG for fast library & initial editor previews.
pub fn encode_preview_jpeg(width: u32, height: u32, rgba: &[u8]) -> Result<Vec<u8>> {
    let pixel_count = (width as usize).saturating_mul(height as usize);
    anyhow::ensure!(rgba.len() >= pixel_count * 4, "rgba buffer too small for {width}x{height}");
    let mut rgb = Vec::with_capacity(pixel_count * 3);
    for px in rgba[..pixel_count * 4].chunks_exact(4) {
        rgb.extend_from_slice(&px[..3]);
    }
    let mut bytes = Vec::with_capacity(32 * 1024);
    let mut encoder = JpegEncoder::new_with_quality(&mut bytes, PREVIEW_JPEG_QUALITY);
    encoder.encode(&rgb, width, height, ColorType::Rgb8.into())?;
    Ok(bytes)
}

/// Render the first frame (0 ms) of a `.kairo`/`.glide` project at low resolution using `gpu`,
/// save it atomically into `<package>/preview.jpg`, and return the JPEG bytes.
pub fn generate_project_preview_with_gpu(path: &Path, gpu: Gpu, max_width: u32) -> Result<Vec<u8>> {
    let pkg = Package::new(path);
    let (proj, rec) = pkg.load()?;
    let mut preview = super::preview::PreviewRenderer::new(gpu, path.to_path_buf(), &proj, &rec);
    let aspect = preview.output_aspect().max(0.25);
    let w = max_width.clamp(64, 1920);
    let h = ((w as f32 / aspect).round() as u32).max(36);
    preview.draw(0.0, (w, h));
    let (rw, rh, rgba) = preview.read_pixels().context("reading preview pixels")?;
    let bytes = encode_preview_jpeg(rw, rh, &rgba)?;
    let _ = pkg.save_preview_bytes(&bytes);
    Ok(bytes)
}

/// Load the already-stored `<package>/preview.jpg` if present; otherwise render the first frame
/// once using `gpu`, persist it to `<package>/preview.jpg`, and return its bytes.
pub fn load_or_generate_project_preview_with_gpu(path: &Path, gpu: &Gpu, max_width: u32) -> Result<Vec<u8>> {
    let pkg = Package::new(path);
    let preview_path = pkg.preview_file();
    if let Ok(bytes) = std::fs::read(&preview_path)
        && !bytes.is_empty()
    {
        return Ok(bytes);
    }
    generate_project_preview_with_gpu(path, gpu.clone(), max_width)
}

/// Return a low-quality first-frame preview of a `.kairo` (or legacy `.glide`) project.
/// Reads the stored `<package>/preview.jpg` directly when present, or generates and persists it once.
pub fn render_project_thumbnail_png(path: &Path, max_width: u32) -> Result<Vec<u8>> {
    let pkg = Package::new(path);
    let preview_path = pkg.preview_file();
    if let Ok(bytes) = std::fs::read(&preview_path)
        && !bytes.is_empty()
    {
        return Ok(bytes);
    }
    let gpu = Gpu::headless()?;
    generate_project_preview_with_gpu(path, gpu, max_width.max(PREVIEW_MAX_WIDTH))
}

/// Render one of the built-in procedural wallpapers as PNG bytes for inspector swatches.
pub fn render_wallpaper_thumbnail_png(id: &str, width: u32, height: u32) -> Result<Vec<u8>> {
    let w = width.clamp(16, 512);
    let h = height.clamp(16, 512);
    let img = crate::render::art::wallpaper(id, w, h);
    let rgba = RgbaImage::from_raw(img.width, img.height, img.rgba).context("building wallpaper thumbnail")?;
    let mut bytes = Vec::new();
    rgba.write_to(&mut Cursor::new(&mut bytes), ImageFormat::Png)?;
    Ok(bytes)
}

/// Delete a `.kairo` (or legacy `.glide`) project package directory.
pub fn delete_project(path: &Path) -> Result<()> {
    let ext = path.extension().and_then(|e| e.to_str()).unwrap_or("");
    anyhow::ensure!(project::is_package_extension(ext), "refusing to delete non-project path: {}", path.display());
    anyhow::ensure!(path.is_dir(), "project package does not exist: {}", path.display());
    std::fs::remove_dir_all(path).with_context(|| format!("deleting {}", path.display()))?;
    Ok(())
}

/// Rename a `.kairo` (or legacy `.glide`) project package folder and its internal project name.
pub fn rename_project(path: &Path, new_name: &str) -> Result<PathBuf> {
    let ext = path.extension().and_then(|e| e.to_str()).unwrap_or("");
    anyhow::ensure!(project::is_package_extension(ext), "refusing to rename non-project path: {}", path.display());
    let cleaned: String = new_name.trim().chars().map(|c| if matches!(c, '/' | ':' | '\\') { '-' } else { c }).collect();
    anyhow::ensure!(!cleaned.is_empty() && !cleaned.starts_with('.'), "project name cannot be empty");
    let dst = path.with_file_name(format!("{cleaned}.{ext}"));
    if dst == path {
        return Ok(dst);
    }
    anyhow::ensure!(!dst.exists(), "a project named {cleaned:?} already exists");
    std::fs::rename(path, &dst).with_context(|| format!("renaming {} to {}", path.display(), dst.display()))?;
    let pkg = Package::new(&dst);
    if let Ok(mut proj) = pkg.load_project() {
        proj.name = cleaned;
        let _ = pkg.save_project(&proj);
    }
    Ok(dst)
}
