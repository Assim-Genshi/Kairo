//! UniFFI bindings for visual capture target discovery (pickable windows & display frames).

use kairo_engine::session::window_catalog;

#[derive(Clone, Debug, uniffi::Record)]
pub struct DisplayFrameDto {
    pub id: u32,
    pub x: f64,
    pub y: f64,
    pub width: f64,
    pub height: f64,
    pub scale: f64,
    pub is_main: bool,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct PickableWindowDto {
    pub id: u32,
    pub app: String,
    pub title: String,
    pub display_id: u32,
    pub x: f64,
    pub y: f64,
    pub width: f64,
    pub height: f64,
    pub z_order: u32,
}

#[uniffi::export]
pub fn list_display_frames() -> Vec<DisplayFrameDto> {
    window_catalog::display_frames()
        .into_iter()
        .map(|d| DisplayFrameDto {
            id: d.id,
            x: d.x,
            y: d.y,
            width: d.width,
            height: d.height,
            scale: d.scale,
            is_main: d.is_main,
        })
        .collect()
}

#[uniffi::export]
pub fn list_pickable_windows() -> Vec<PickableWindowDto> {
    window_catalog::list_all()
        .into_iter()
        .map(|w| PickableWindowDto {
            id: w.id,
            app: w.app,
            title: w.title,
            display_id: w.display_id,
            x: w.rect.x,
            y: w.rect.y,
            width: w.rect.w,
            height: w.rect.h,
            z_order: w.z_order.min(u32::MAX as usize) as u32,
        })
        .collect()
}
