//! Capture device discovery, recent project scanning, and thumbnail rendering.

use std::io::Cursor;
use std::path::{Path, PathBuf};
use std::time::UNIX_EPOCH;

use anyhow::{Context, Result};
use image::{ImageFormat, RgbaImage};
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
            if path.extension().and_then(|x| x.to_str()) != Some(project::EXTENSION) {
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

/// Render a representative thumbnail frame of a `.glide` project as PNG bytes.
pub fn render_project_thumbnail_png(path: &Path, max_width: u32) -> Result<Vec<u8>> {
    let pkg = Package::new(path);
    let (proj, rec) = pkg.load()?;
    let gpu = Gpu::headless()?;
    let mut preview = super::preview::PreviewRenderer::new(gpu, path.to_path_buf(), &proj, &rec);
    let aspect = preview.output_aspect().max(0.25);
    let w = max_width.clamp(64, 1920);
    let h = ((w as f32 / aspect).round() as u32).max(36);
    let sample_ms = (preview.scene.duration() * 0.2).min(1500.0);
    preview.draw(sample_ms, (w, h));
    let (rw, rh, rgba) = preview.read_pixels().context("reading preview pixels")?;
    let img = RgbaImage::from_raw(rw, rh, rgba).context("building thumbnail image")?;
    let mut bytes = Vec::new();
    img.write_to(&mut Cursor::new(&mut bytes), ImageFormat::Png)?;
    Ok(bytes)
}
