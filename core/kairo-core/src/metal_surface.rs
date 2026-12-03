//! Zero-copy Metal `CAMetalLayer` bridge for SwiftUI / AppKit views.
//!
//! Swift creates an `NSView` whose backing layer is a `CAMetalLayer`, then passes
//! `Unmanaged.passUnretained(metalLayer).toOpaque()` to `kairo_metal_surface_create`.
//! All rendering happens directly on the shared Metal `wgpu::Device` with zero CPU readback.

use std::ffi::c_void;

use kairo_engine::render::{Gpu, OUTPUT_FORMAT};

use crate::{editor_registry, live_registry, shared_gpu};

pub struct KairoMetalSurface {
    gpu: Gpu,
    surface: wgpu::Surface<'static>,
    config: wgpu::SurfaceConfiguration,
}

impl KairoMetalSurface {
    fn reconfigure(&mut self, width: u32, height: u32) {
        self.config.width = width.max(1);
        self.config.height = height.max(1);
        self.surface.configure(&self.gpu.device, &self.config);
    }

    fn acquire_frame(&mut self) -> Option<wgpu::SurfaceTexture> {
        match self.surface.get_current_texture() {
            wgpu::CurrentSurfaceTexture::Success(frame) | wgpu::CurrentSurfaceTexture::Suboptimal(frame) => Some(frame),
            wgpu::CurrentSurfaceTexture::Lost | wgpu::CurrentSurfaceTexture::Outdated => {
                self.surface.configure(&self.gpu.device, &self.config);
                match self.surface.get_current_texture() {
                    wgpu::CurrentSurfaceTexture::Success(frame) | wgpu::CurrentSurfaceTexture::Suboptimal(frame) => Some(frame),
                    _ => None,
                }
            }
            _ => None,
        }
    }
}

/// # Safety
/// `ca_metal_layer` must be a valid non-null `CAMetalLayer*` that outlives the returned handle.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn kairo_metal_surface_create(ca_metal_layer: *mut c_void, width: u32, height: u32) -> *mut KairoMetalSurface {
    if ca_metal_layer.is_null() {
        return std::ptr::null_mut();
    }
    let Ok(gpu) = shared_gpu() else {
        return std::ptr::null_mut();
    };
    let surface = match unsafe { gpu.instance.create_surface_unsafe(wgpu::SurfaceTargetUnsafe::CoreAnimationLayer(ca_metal_layer)) } {
        Ok(s) => s,
        Err(_) => return std::ptr::null_mut(),
    };
    let caps = surface.get_capabilities(&gpu.adapter);
    let alpha_mode = if caps.alpha_modes.contains(&wgpu::CompositeAlphaMode::Opaque) {
        wgpu::CompositeAlphaMode::Opaque
    } else if caps.alpha_modes.contains(&wgpu::CompositeAlphaMode::PostMultiplied) {
        wgpu::CompositeAlphaMode::PostMultiplied
    } else {
        caps.alpha_modes.first().copied().unwrap_or(wgpu::CompositeAlphaMode::Auto)
    };
    let format = if caps.formats.contains(&OUTPUT_FORMAT) {
        OUTPUT_FORMAT
    } else {
        caps.formats.first().copied().unwrap_or(OUTPUT_FORMAT)
    };
    let config = wgpu::SurfaceConfiguration {
        usage: wgpu::TextureUsages::RENDER_ATTACHMENT,
        format,
        width: width.max(1),
        height: height.max(1),
        present_mode: wgpu::PresentMode::AutoVsync,
        desired_maximum_frame_latency: 2,
        alpha_mode,
        view_formats: vec![],
        color_space: Default::default(),
    };
    surface.configure(&gpu.device, &config);
    Box::into_raw(Box::new(KairoMetalSurface { gpu, surface, config }))
}

/// # Safety
/// `surface` must be a valid pointer returned by `kairo_metal_surface_create`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn kairo_metal_surface_resize(surface: *mut KairoMetalSurface, width: u32, height: u32) -> bool {
    let Some(surf) = (unsafe { surface.as_mut() }) else {
        return false;
    };
    let (w, h) = (width.max(1), height.max(1));
    if surf.config.width != w || surf.config.height != h {
        surf.reconfigure(w, h);
    }
    true
}

/// # Safety
/// `surface` must be a valid pointer returned by `kairo_metal_surface_create`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn kairo_metal_surface_render_editor(surface: *mut KairoMetalSurface, editor_surface_id: u64, playback_ms: f64) -> bool {
    let Some(surf) = (unsafe { surface.as_mut() }) else {
        return false;
    };
    let session = {
        let reg = editor_registry().lock().unwrap_or_else(|e| e.into_inner());
        reg.get(&editor_surface_id).and_then(|w| w.upgrade())
    };
    let Some(session) = session else {
        return false;
    };
    let Some(frame) = surf.acquire_frame() else {
        return false;
    };
    let view = frame.texture.create_view(&Default::default());
    let size = (surf.config.width, surf.config.height);
    {
        let mut ed = session.lock().unwrap_or_else(|e| e.into_inner());
        ed.preview.present_to_view(playback_ms, &view, size);
    }
    surf.gpu.queue.present(frame);
    true
}

/// # Safety
/// `surface` must be a valid pointer returned by `kairo_metal_surface_create`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn kairo_metal_surface_render_live(surface: *mut KairoMetalSurface, live_surface_id: u64) -> bool {
    let Some(surf) = (unsafe { surface.as_mut() }) else {
        return false;
    };
    let session = {
        let reg = live_registry().lock().unwrap_or_else(|e| e.into_inner());
        reg.get(&live_surface_id).and_then(|w| w.upgrade())
    };
    let Some(session) = session else {
        return false;
    };
    let Some(frame) = surf.acquire_frame() else {
        return false;
    };
    let view = frame.texture.create_view(&Default::default());
    let size = (surf.config.width, surf.config.height);
    let drawn = {
        let mut live = session.lock().unwrap_or_else(|e| e.into_inner());
        live.present_to_view(&view, size)
    };
    if drawn {
        surf.gpu.queue.present(frame);
    }
    drawn
}

/// # Safety
/// `surface` must be null or a valid pointer returned by `kairo_metal_surface_create`, destroyed once.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn kairo_metal_surface_destroy(surface: *mut KairoMetalSurface) {
    if !surface.is_null() {
        drop(unsafe { Box::from_raw(surface) });
    }
}
