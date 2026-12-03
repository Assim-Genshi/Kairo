//! Runtime info, macOS TCC permissions, persisted settings JSON, style presets,
//! and synthetic demo project creation.

use std::path::PathBuf;
use std::time::Duration;

use kairo_engine::capture::tcc::{self, Status};
use kairo_engine::project::model::Style;
use kairo_engine::project::presets;
use kairo_engine::session::settings::Settings;
use serde::{Deserialize, Serialize};

use crate::{API_VERSION, KairoError, SCHEMA_VERSION};

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum PermissionStatus {
    Granted,
    Denied,
    NotDetermined,
    Restricted,
}

impl From<Status> for PermissionStatus {
    fn from(s: Status) -> Self {
        match s {
            Status::Granted => PermissionStatus::Granted,
            Status::Denied => PermissionStatus::Denied,
            Status::NotDetermined => PermissionStatus::NotDetermined,
            Status::Restricted => PermissionStatus::Restricted,
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum PermissionKind {
    ScreenRecording,
    Microphone,
    Camera,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct PermissionsDto {
    pub screen_recording: PermissionStatus,
    pub microphone: PermissionStatus,
    pub camera: PermissionStatus,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct PresetDto {
    pub name: String,
    pub path: String,
    pub is_default: bool,
}

#[derive(Serialize, Deserialize)]
struct VersionedEnvelope<T> {
    schema_version: u32,
    data: T,
}

#[uniffi::export]
pub fn api_version() -> u32 {
    API_VERSION
}

#[uniffi::export]
pub fn schema_version() -> u32 {
    SCHEMA_VERSION
}

#[uniffi::export]
pub fn is_light_mode() -> bool {
    kairo_engine::hw::light()
}

#[uniffi::export]
pub fn default_projects_dir() -> String {
    kairo_engine::project::projects_dir().to_string_lossy().into_owned()
}

#[uniffi::export]
pub fn permissions_status() -> PermissionsDto {
    let (screen, mic, camera) = tcc::report();
    PermissionsDto {
        screen_recording: screen.into(),
        microphone: mic.into(),
        camera: camera.into(),
    }
}

#[uniffi::export]
pub fn request_permission(kind: PermissionKind) -> PermissionsDto {
    match kind {
        PermissionKind::ScreenRecording => tcc::request_all(true, false, false, Duration::from_secs(1)),
        PermissionKind::Microphone => tcc::request_all(false, true, false, Duration::from_secs(30)),
        PermissionKind::Camera => tcc::request_all(false, false, true, Duration::from_secs(30)),
    }
    permissions_status()
}

/// Load persisted `Settings` wrapped in `{ "schema_version": 1, "data": ... }`.
#[uniffi::export]
pub fn load_settings_json() -> Result<String, KairoError> {
    let env = VersionedEnvelope { schema_version: SCHEMA_VERSION, data: Settings::load() };
    Ok(serde_json::to_string(&env)?)
}

/// Save `Settings` from either a versioned envelope or raw `Settings` JSON.
#[uniffi::export]
pub fn save_settings_json(json: String) -> Result<(), KairoError> {
    let settings: Settings = if let Ok(env) = serde_json::from_str::<VersionedEnvelope<Settings>>(&json) {
        if env.schema_version != SCHEMA_VERSION {
            return Err(KairoError::InvalidArgument {
                message: format!("settings schema version mismatch: expected {SCHEMA_VERSION}, got {}", env.schema_version),
            });
        }
        env.data
    } else {
        serde_json::from_str(&json)?
    };
    settings.save()?;
    Ok(())
}

#[uniffi::export]
pub fn list_presets() -> Vec<PresetDto> {
    let def = presets::default_name();
    presets::list()
        .into_iter()
        .map(|p| PresetDto { is_default: def.as_deref() == Some(p.name.as_str()), name: p.name, path: p.path.to_string_lossy().into_owned() })
        .collect()
}

#[uniffi::export]
pub fn load_preset_style_json(name: String) -> Result<String, KairoError> {
    let found = presets::list()
        .into_iter()
        .find(|p| p.name == name)
        .ok_or_else(|| KairoError::NotFound { message: format!("preset {name:?} not found") })?;
    let style = presets::load(&found)?;
    Ok(serde_json::to_string(&style)?)
}

#[uniffi::export]
pub fn save_preset_style_json(name: String, style_json: String, package_dir: Option<String>) -> Result<PresetDto, KairoError> {
    let style: Style = serde_json::from_str(&style_json)?;
    let pkg_path = package_dir.map(PathBuf::from);
    let saved = presets::save(&name, &style, pkg_path.as_deref())?;
    let is_default = presets::default_name().as_deref() == Some(saved.name.as_str());
    Ok(PresetDto { name: saved.name, path: saved.path.to_string_lossy().into_owned(), is_default })
}

#[uniffi::export]
pub fn set_default_preset(name: Option<String>) -> Result<(), KairoError> {
    presets::set_default(name.as_deref())?;
    Ok(())
}

#[uniffi::export]
pub fn delete_preset(name: String) -> Result<(), KairoError> {
    let found = presets::list()
        .into_iter()
        .find(|p| p.name == name)
        .ok_or_else(|| KairoError::NotFound { message: format!("preset {name:?} not found") })?;
    presets::delete(&found)?;
    Ok(())
}

/// Generate a synthetic `.glide` demo project (requires no macOS capture permissions).
#[uniffi::export]
pub fn create_synthetic_project(output_path: String, duration_secs: f64, width: u32, height: u32) -> Result<String, KairoError> {
    let path = PathBuf::from(&output_path);
    kairo_engine::synth::write_package(&path, duration_secs.clamp(0.5, 60.0), width.max(320), height.max(240))?;
    if let Ok(gpu) = crate::shared_gpu() {
        let _ = kairo_engine::session::devices::generate_project_preview_with_gpu(
            &path,
            gpu,
            kairo_engine::session::devices::PREVIEW_MAX_WIDTH,
        );
    }
    Ok(path.to_string_lossy().into_owned())
}
