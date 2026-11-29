//! Recording controller handle exposed via UniFFI.

use std::path::PathBuf;
use std::sync::Mutex;

use kairo_engine::engine::geom::Rect;
use kairo_engine::project::model::CameraStyle;
use kairo_engine::recorder::{Options, Recorder, Target};
use serde::Deserialize;

use crate::KairoError;

#[derive(Clone, Debug, uniffi::Enum)]
pub enum RecordTargetDto {
    Display { id: u32 },
    Window { id: u32 },
    Area { display_id: u32, x: f64, y: f64, width: f64, height: f64 },
    Device { id: String },
    Pattern,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct RecordOptionsDto {
    pub target: RecordTargetDto,
    pub system_audio: bool,
    pub mic_enabled: bool,
    pub mic_id: Option<String>,
    pub camera_enabled: bool,
    pub camera_id: Option<String>,
    /// Optional JSON-serialized `CameraStyle`.
    pub camera_style_json: Option<String>,
    pub fps: u32,
    pub record_keys: bool,
    pub output_dir: Option<String>,
    pub project_name: Option<String>,
    pub hide_desktop_icons: bool,
    pub hide_dock: bool,
}

#[derive(Deserialize)]
struct CameraStyleWrapper(CameraStyle);

#[derive(uniffi::Object)]
pub struct RecorderHandle {
    inner: Mutex<Option<Recorder>>,
}

#[uniffi::export]
impl RecorderHandle {
    #[uniffi::constructor]
    pub fn start(options: RecordOptionsDto) -> Result<Self, KairoError> {
        let target = match options.target {
            RecordTargetDto::Display { id } => Target::Display { id },
            RecordTargetDto::Window { id } => Target::Window { id },
            RecordTargetDto::Area { display_id, x, y, width, height } => Target::Area {
                display: display_id,
                rect: Rect::new(x, y, width, height),
            },
            RecordTargetDto::Device { id } => Target::Device { id },
            RecordTargetDto::Pattern => Target::Pattern,
        };
        let camera_style = match options.camera_style_json {
            Some(ref s) if !s.trim().is_empty() => Some(serde_json::from_str::<CameraStyleWrapper>(s)?.0),
            _ => None,
        };
        let opts = Options {
            target,
            system_audio: options.system_audio,
            mic: options.mic_enabled.then_some(options.mic_id),
            camera: options.camera_enabled.then_some(options.camera_id),
            camera_style,
            fps: options.fps.clamp(10, 60),
            keys: options.record_keys,
            dir: options.output_dir.map(PathBuf::from).unwrap_or_else(kairo_engine::project::projects_dir),
            name: options.project_name,
            hide_desktop_icons: options.hide_desktop_icons,
            hide_dock: options.hide_dock,
            exclude_own_audio: true,
        };
        let rec = Recorder::start(opts)?;
        Ok(RecorderHandle { inner: Mutex::new(Some(rec)) })
    }

    pub fn toggle_pause(&self) -> bool {
        let mut guard = self.inner.lock().unwrap_or_else(|e| e.into_inner());
        let Some(rec) = guard.as_mut() else { return false };
        if rec.is_paused() {
            rec.resume();
        } else {
            rec.pause();
        }
        rec.is_paused()
    }

    pub fn is_paused(&self) -> bool {
        let guard = self.inner.lock().unwrap_or_else(|e| e.into_inner());
        guard.as_ref().is_some_and(|r| r.is_paused())
    }

    pub fn elapsed_secs(&self) -> f64 {
        let guard = self.inner.lock().unwrap_or_else(|e| e.into_inner());
        guard.as_ref().map_or(0.0, |r| r.elapsed())
    }

    pub fn has_frames(&self) -> bool {
        let guard = self.inner.lock().unwrap_or_else(|e| e.into_inner());
        guard.as_ref().is_some_and(|r| r.has_frames())
    }

    pub fn stop(&self) -> Result<String, KairoError> {
        let mut guard = self.inner.lock().unwrap_or_else(|e| e.into_inner());
        let rec = guard.take().ok_or_else(|| KairoError::InvalidArgument { message: "recording already finished".into() })?;
        let path = rec.stop()?;
        Ok(path.to_string_lossy().into_owned())
    }

    pub fn cancel(&self) {
        let mut guard = self.inner.lock().unwrap_or_else(|e| e.into_inner());
        if let Some(rec) = guard.take() {
            rec.cancel();
        }
    }
}
