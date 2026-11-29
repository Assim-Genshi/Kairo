//! Live recording-setup preview handle (display, window, area, camera, iOS device)
//! backed by `LivePreviewSession` and rendered via `kairo_metal_surface_render_live`.

use std::sync::{Arc, Mutex};

use kairo_engine::capture::preview::Source;
use kairo_engine::session::live::LivePreviewSession;

use crate::{KairoError, register_live, shared_gpu};

#[derive(Clone, Debug, uniffi::Enum)]
pub enum LiveSourceDto {
    Display { id: u32 },
    Window { id: u32 },
    Area { display_id: u32, x: f64, y: f64, width: f64, height: f64 },
    Camera { id: Option<String> },
    Device { id: String },
}

impl From<LiveSourceDto> for Source {
    fn from(s: LiveSourceDto) -> Self {
        match s {
            LiveSourceDto::Display { id } => Source::Display { id },
            LiveSourceDto::Window { id } => Source::Window { id },
            LiveSourceDto::Area { display_id, x, y, width, height } => Source::Area { display: display_id, rect: [x, y, width, height] },
            LiveSourceDto::Camera { id } => Source::Camera { id },
            LiveSourceDto::Device { id } => Source::Device { id },
        }
    }
}

#[derive(uniffi::Object)]
pub struct LivePreviewHandle {
    session: Arc<Mutex<LivePreviewSession>>,
    surface_id: u64,
}

#[uniffi::export]
impl LivePreviewHandle {
    #[uniffi::constructor]
    pub fn new() -> Result<Self, KairoError> {
        let gpu = shared_gpu()?;
        let session = Arc::new(Mutex::new(LivePreviewSession::new(gpu)));
        let surface_id = register_live(&session);
        Ok(LivePreviewHandle { session, surface_id })
    }

    /// Pass this ID to `kairo_metal_surface_render_live` from Swift's `KairoMetalView`.
    pub fn surface_id(&self) -> u64 {
        self.surface_id
    }

    pub fn start(&self, source: LiveSourceDto, max_px: u32, fps: u32, capture_audio_meter: bool) -> Result<(), KairoError> {
        let mut s = self.session.lock().unwrap_or_else(|e| e.into_inner());
        s.start(source.into(), max_px, fps.clamp(5, 60), capture_audio_meter)?;
        Ok(())
    }

    pub fn stop(&self) {
        let mut s = self.session.lock().unwrap_or_else(|e| e.into_inner());
        s.stop();
    }

    pub fn is_running(&self) -> bool {
        let s = self.session.lock().unwrap_or_else(|e| e.into_inner());
        s.is_running()
    }

    pub fn audio_level(&self) -> f32 {
        let s = self.session.lock().unwrap_or_else(|e| e.into_inner());
        s.audio_level()
    }
}
