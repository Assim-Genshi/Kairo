//! Device discovery, recent project scanning, PNG thumbnails, window resizing,
//! and live microphone level metering.

use std::path::PathBuf;
use std::sync::{Mutex, OnceLock};

use kairo_engine::capture::meter::MicMeter;
use kairo_engine::project::Package;
use kairo_engine::session::devices::{self, Devices};

use crate::{KairoError, shared_gpu};

#[derive(Clone, Debug, uniffi::Record)]
pub struct DisplayDto {
    pub id: u32,
    pub label: String,
    pub width_points: u32,
    pub height_points: u32,
    pub width_pixels: u32,
    pub height_pixels: u32,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct DeviceDto {
    pub id: String,
    pub name: String,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct WindowDto {
    pub id: u32,
    pub label: String,
    pub width: f64,
    pub height: f64,
    pub display_width: f64,
    pub display_height: f64,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct DevicesDto {
    pub displays: Vec<DisplayDto>,
    pub windows: Vec<WindowDto>,
    pub cameras: Vec<DeviceDto>,
    pub mics: Vec<DeviceDto>,
    pub ios_devices: Vec<DeviceDto>,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct ProjectSummaryDto {
    pub path: String,
    pub name: String,
    pub modified_epoch_ms: u64,
    pub duration_ms: f64,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct Size2D {
    pub width: f64,
    pub height: f64,
}

#[uniffi::export]
pub fn refresh_devices() -> DevicesDto {
    let d = Devices::load();
    DevicesDto {
        displays: d
            .displays
            .into_iter()
            .map(|x| DisplayDto {
                id: x.id,
                label: x.label,
                width_points: x.width_points,
                height_points: x.height_points,
                width_pixels: x.width_pixels,
                height_pixels: x.height_pixels,
            })
            .collect(),
        windows: d
            .windows
            .into_iter()
            .map(|x| WindowDto {
                id: x.id,
                label: x.label,
                width: x.width,
                height: x.height,
                display_width: x.display_width,
                display_height: x.display_height,
            })
            .collect(),
        cameras: d.cameras.into_iter().map(|x| DeviceDto { id: x.id, name: x.name }).collect(),
        mics: d.mics.into_iter().map(|x| DeviceDto { id: x.id, name: x.name }).collect(),
        ios_devices: d.ios.into_iter().map(|x| DeviceDto { id: x.id, name: x.name }).collect(),
    }
}

#[uniffi::export]
pub fn scan_projects(dir: String) -> Vec<ProjectSummaryDto> {
    devices::scan_projects(&PathBuf::from(dir))
        .into_iter()
        .map(|p| ProjectSummaryDto {
            path: p.path.to_string_lossy().into_owned(),
            name: p.name,
            modified_epoch_ms: p.modified_epoch_ms,
            duration_ms: p.duration_ms,
        })
        .collect()
}

#[uniffi::export]
pub fn render_project_thumbnail_png(path: String, max_width: u32) -> Result<Vec<u8>, KairoError> {
    let package_path = PathBuf::from(path);
    let preview_path = Package::new(&package_path).preview_file();
    if let Ok(bytes) = std::fs::read(&preview_path)
        && !bytes.is_empty()
    {
        return Ok(bytes);
    }
    // Serialize legacy thumbnail backfill so opening a Library with many older
    // projects reuses the shared GPU cleanly without thrashing Metal/VideoToolbox.
    static GEN_LOCK: OnceLock<Mutex<()>> = OnceLock::new();
    let _guard = GEN_LOCK.get_or_init(|| Mutex::new(())).lock().unwrap_or_else(|e| e.into_inner());
    let gpu = shared_gpu()?;
    Ok(devices::load_or_generate_project_preview_with_gpu(
        &package_path,
        &gpu,
        max_width.max(devices::PREVIEW_MAX_WIDTH),
    )?)
}

#[uniffi::export]
pub fn delete_project(path: String) -> Result<(), KairoError> {
    Ok(devices::delete_project(&PathBuf::from(path))?)
}

#[uniffi::export]
pub fn rename_project(path: String, new_name: String) -> Result<String, KairoError> {
    let renamed = devices::rename_project(&PathBuf::from(path), &new_name)?;
    Ok(renamed.to_string_lossy().into_owned())
}

#[uniffi::export]
pub fn resize_target_window(window_id: u32, width: f64, height: f64) -> Result<Size2D, KairoError> {
    let (w, h) = kairo_engine::capture::winsize::resize(window_id, width, height)?;
    Ok(Size2D { width: w, height: h })
}

#[derive(uniffi::Object)]
pub struct MicMeterHandle {
    inner: Mutex<Option<MicMeter>>,
}

#[uniffi::export]
impl MicMeterHandle {
    #[uniffi::constructor]
    pub fn start(mic_name: Option<String>) -> Result<Self, KairoError> {
        let meter = MicMeter::start(mic_name.as_deref())?;
        Ok(MicMeterHandle { inner: Mutex::new(Some(meter)) })
    }

    pub fn poll_level(&self) -> f32 {
        let guard = self.inner.lock().unwrap_or_else(|e| e.into_inner());
        guard.as_ref().map_or(0.0, |m| m.take_level())
    }

    pub fn stop(&self) {
        let mut guard = self.inner.lock().unwrap_or_else(|e| e.into_inner());
        *guard = None;
    }
}
