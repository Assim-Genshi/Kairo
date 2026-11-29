//! Headless live preview session for recording setup (display, window, area,
//! camera, or USB iOS device), rendering zero-copy IOSurface frames onto any
//! `wgpu::TextureView` (such as a `CAMetalLayer` drawable).

use anyhow::Result;

use crate::capture::preview::{LivePreview, Source};
use crate::render::interop::{TextureCache, Wrapped};
use crate::render::{Gpu, Renderer};

pub struct LivePreviewSession {
    preview: Option<LivePreview>,
    renderer: Renderer,
    cache: Option<TextureCache>,
    latest: Option<Wrapped>,
    source: Option<Source>,
}

impl LivePreviewSession {
    pub fn new(gpu: Gpu) -> Self {
        let cache = TextureCache::new(&gpu.device);
        let renderer = Renderer::new(gpu);
        LivePreviewSession { preview: None, renderer, cache, latest: None, source: None }
    }

    pub fn start(&mut self, source: Source, max_px: u32, fps: u32, audio: bool) -> Result<()> {
        self.stop();
        let cap_px = if max_px == 0 && crate::hw::light() { crate::hw::LIGHT_PREVIEW_EDGE } else { max_px };
        let live = LivePreview::start(&source, cap_px, fps, audio, || {})?;
        self.source = Some(source);
        self.preview = Some(live);
        self.latest = None;
        Ok(())
    }

    pub fn stop(&mut self) {
        self.preview = None;
        self.latest = None;
        self.source = None;
    }

    pub fn is_running(&self) -> bool {
        self.preview.is_some()
    }

    pub fn audio_level(&self) -> f32 {
        self.preview.as_ref().map_or(0.0, |p| p.take_level())
    }

    /// Pull the newest captured IOSurface frame (if any) and blit it aspect-fitted
    /// onto `dst_view`. Returns true if a frame was drawn.
    pub fn present_to_view(&mut self, dst_view: &wgpu::TextureView, dst_size: (u32, u32)) -> bool {
        if let Some(live) = &self.preview {
            live.set_target(dst_size.0, dst_size.1);
            if let Some(pb) = live.take_buffer()
                && let Some(cache) = &self.cache
                && let Some(wrapped) = cache.wrap(&pb, wgpu::TextureUsages::TEXTURE_BINDING)
            {
                self.latest = Some(wrapped);
            }
        }
        let Some(wr) = &self.latest else { return false };
        let gpu = self.renderer.gpu().clone();
        let mut enc = gpu.device.create_command_encoder(&Default::default());
        self.renderer.blit_fit(&wr.view, wr.size, dst_view, dst_size, &mut enc);
        gpu.queue.submit([enc.finish()]);
        true
    }
}
