#pragma once

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct KairoMetalSurface KairoMetalSurface;

/// Attach a `CAMetalLayer*` (from an `NSView` in SwiftUI/AppKit) to Kairo's shared Metal GPU device.
/// Returns NULL if Metal or surface creation fails.
KairoMetalSurface* kairo_metal_surface_create(void* ca_metal_layer, uint32_t width, uint32_t height);

/// Resize the swapchain surface to match the backing pixel dimensions of the `CAMetalLayer`.
bool kairo_metal_surface_resize(KairoMetalSurface* surface, uint32_t width, uint32_t height);

/// Render an editor frame at `playback_ms` directly onto the `CAMetalLayer` (zero CPU readback).
bool kairo_metal_surface_render_editor(KairoMetalSurface* surface, uint64_t editor_surface_id, double playback_ms);

/// Render the latest live recording-setup preview frame directly onto the `CAMetalLayer` (zero CPU readback).
bool kairo_metal_surface_render_live(KairoMetalSurface* surface, uint64_t live_surface_id);

/// Release the surface and detach from the `CAMetalLayer`.
void kairo_metal_surface_destroy(KairoMetalSurface* surface);

#ifdef __cplusplus
}
#endif
