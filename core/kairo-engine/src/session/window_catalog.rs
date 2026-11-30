//! Recordable window catalog and display frames for visual window/area pickers.
//!
//! Computes display-local top-left point coordinates (matching ScreenCaptureKit
//! `SCWindow.frame` and `Target::Area` coordinates) ordered front-to-back.

use objc2_core_foundation::CGRect;
use objc2_core_graphics::{CGDisplayCopyDisplayMode, CGDisplayMode};

use crate::capture::{screen, winsize};
use crate::engine::geom::{Rect, Vec2};

/// Minimum visible width/height (in points) for a window to appear in the picker.
pub const MIN_VISIBLE_EXTENT: f64 = 40.0;

#[link(name = "CoreGraphics", kind = "framework")]
unsafe extern "C" {
    fn CGMainDisplayID() -> u32;
    fn CGGetActiveDisplayList(max: u32, displays: *mut u32, count: *mut u32) -> i32;
    fn CGDisplayBounds(display: u32) -> CGRect;
}

/// Geometry of an active macOS display in global CoreGraphics coordinates (top-left origin).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct DisplayFrame {
    pub id: u32,
    pub x: f64,
    pub y: f64,
    pub width: f64,
    pub height: f64,
    pub scale: f64,
    pub is_main: bool,
}

/// An on-screen recordable window positioned in display-local top-left points.
#[derive(Clone, Debug, PartialEq)]
pub struct PickableWindow {
    pub id: u32,
    pub app: String,
    pub title: String,
    pub display_id: u32,
    /// Frame relative to `display_id`'s top-left corner, in points.
    pub rect: Rect,
    /// Front-to-back stacking rank (`0` = frontmost).
    pub z_order: usize,
}

/// Raw global window snapshot before display-local projection (separated for pure unit testing).
#[derive(Clone, Debug)]
pub struct RawWindowSnapshot {
    pub id: u32,
    pub app: String,
    pub title: String,
    pub global_rect: Rect,
}

/// Active display frames in CoreGraphics global coordinates.
pub fn display_frames() -> Vec<DisplayFrame> {
    let main_id = unsafe { CGMainDisplayID() };
    let mut ids = [0u32; 16];
    let mut count = 0u32;
    let status = unsafe { CGGetActiveDisplayList(ids.len() as u32, ids.as_mut_ptr(), &mut count) };
    let active_ids: Vec<u32> = if status == 0 && count > 0 {
        ids[..count as usize].to_vec()
    } else {
        vec![main_id]
    };

    active_ids
        .into_iter()
        .map(|id| {
            let bounds = unsafe { CGDisplayBounds(id) };
            let mode = CGDisplayCopyDisplayMode(id);
            let px_w = CGDisplayMode::pixel_width(mode.as_deref()) as f64;
            let scale = if bounds.size.width > 0.0 && px_w > 0.0 {
                (px_w / bounds.size.width).max(1.0)
            } else {
                2.0
            };
            DisplayFrame {
                id,
                x: bounds.origin.x,
                y: bounds.origin.y,
                width: bounds.size.width,
                height: bounds.size.height,
                scale,
                is_main: id == main_id,
            }
        })
        .collect()
}

/// Project global windows onto each display, filtering out windows with less than
/// `MIN_VISIBLE_EXTENT` points visible on a display, sorted front-to-back per display.
pub fn project_windows(
    raw: &[RawWindowSnapshot],
    displays: &[DisplayFrame],
    front_to_back: &[u32],
) -> Vec<PickableWindow> {
    let mut result = Vec::new();
    for d in displays {
        let display_bounds = Rect::new(0.0, 0.0, d.width, d.height);
        let mut on_display: Vec<PickableWindow> = raw
            .iter()
            .filter_map(|w| {
                let local = Rect::new(
                    w.global_rect.x - d.x,
                    w.global_rect.y - d.y,
                    w.global_rect.w,
                    w.global_rect.h,
                );
                let visible = intersect_rect(local, display_bounds)?;
                if visible.w < MIN_VISIBLE_EXTENT || visible.h < MIN_VISIBLE_EXTENT {
                    return None;
                }
                let z_order = front_to_back.iter().position(|&id| id == w.id).unwrap_or(usize::MAX);
                Some(PickableWindow {
                    id: w.id,
                    app: w.app.clone(),
                    title: w.title.clone(),
                    display_id: d.id,
                    rect: local,
                    z_order,
                })
            })
            .collect();

        on_display.sort_by_key(|w| w.z_order);
        result.extend(on_display);
    }
    result
}

/// List recordable on-screen windows (excluding Kairo's own process) across all displays,
/// ordered front-to-back per display.
pub fn list_all() -> Vec<PickableWindow> {
    let displays = display_frames();
    let Ok(all) = screen::windows() else {
        return vec![];
    };
    let me = std::process::id() as i32;
    let raw: Vec<RawWindowSnapshot> = all
        .into_iter()
        .filter(|w| unsafe { w.window.owningApplication().is_none_or(|a| a.processID() != me) })
        .map(|w| {
            let f = unsafe { w.window.frame() };
            RawWindowSnapshot {
                id: w.id,
                app: w.app,
                title: w.title,
                global_rect: Rect::new(f.origin.x, f.origin.y, f.size.width, f.size.height),
            }
        })
        .collect();
    let order = winsize::front_to_back();
    project_windows(&raw, &displays, &order)
}

/// Pure hit-test: returns the frontmost window on `display_id` whose rect contains `point`.
pub fn window_at(windows: &[PickableWindow], display_id: u32, point: Vec2) -> Option<&PickableWindow> {
    windows
        .iter()
        .filter(|w| w.display_id == display_id && w.rect.contains(point))
        .min_by_key(|w| w.z_order)
}

fn intersect_rect(a: Rect, b: Rect) -> Option<Rect> {
    let x0 = a.x.max(b.x);
    let y0 = a.y.max(b.y);
    let x1 = (a.x + a.w).min(b.x + b.w);
    let y1 = (a.y + a.h).min(b.y + b.h);
    if x1 > x0 && y1 > y0 {
        Some(Rect::new(x0, y0, x1 - x0, y1 - y0))
    } else {
        None
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::engine::geom::v2;

    fn display(id: u32, x: f64, y: f64, w: f64, h: f64) -> DisplayFrame {
        DisplayFrame { id, x, y, width: w, height: h, scale: 2.0, is_main: id == 1 }
    }

    fn raw(id: u32, app: &str, x: f64, y: f64, w: f64, h: f64) -> RawWindowSnapshot {
        RawWindowSnapshot { id, app: app.into(), title: format!("Win {id}"), global_rect: Rect::new(x, y, w, h) }
    }

    #[test]
    fn projects_display_local_coords_and_filters_small_or_offscreen() {
        let displays = vec![
            display(1, 0.0, 0.0, 1440.0, 900.0),
            display(2, 1440.0, 0.0, 1920.0, 1080.0),
        ];
        let raws = vec![
            raw(10, "Back", 0.0, 0.0, 1000.0, 800.0),
            raw(20, "Front", 100.0, 100.0, 400.0, 300.0),
            raw(30, "Tiny", 200.0, 200.0, 20.0, 20.0),
            raw(40, "SecondMonitor", 1540.0, 50.0, 800.0, 600.0),
            raw(50, "Offscreen", -500.0, -500.0, 200.0, 200.0),
        ];
        // Frontmost order: 20, 40, 10
        let projected = project_windows(&raws, &displays, &[20, 40, 10]);

        let d1: Vec<_> = projected.iter().filter(|w| w.display_id == 1).collect();
        assert_eq!(d1.len(), 2);
        assert_eq!(d1[0].id, 20);
        assert_eq!(d1[1].id, 10);

        let d2: Vec<_> = projected.iter().filter(|w| w.display_id == 2).collect();
        assert_eq!(d2.len(), 1);
        assert_eq!(d2[0].id, 40);
        assert_eq!(d2[0].rect, Rect::new(100.0, 50.0, 800.0, 600.0));
    }

    #[test]
    fn frontmost_window_wins_hit_test() {
        let displays = vec![display(1, 0.0, 0.0, 1440.0, 900.0)];
        let raws = vec![
            raw(1, "Back", 0.0, 0.0, 1000.0, 800.0),
            raw(2, "Front", 100.0, 100.0, 400.0, 300.0),
        ];
        let projected = project_windows(&raws, &displays, &[2, 1]);

        assert_eq!(window_at(&projected, 1, v2(200.0, 200.0)).map(|w| w.id), Some(2));
        assert_eq!(window_at(&projected, 1, v2(800.0, 600.0)).map(|w| w.id), Some(1));
        assert!(window_at(&projected, 1, v2(1200.0, 850.0)).is_none());
        assert!(window_at(&projected, 99, v2(200.0, 200.0)).is_none());
    }
}
