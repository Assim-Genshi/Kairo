//! Kairo Core FFI: UniFFI Swift bindings + minimal C-ABI `CAMetalLayer` shim.

pub mod api;
pub mod metal_surface;

use std::collections::HashMap;
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Mutex, OnceLock, Weak};

use kairo_engine::render::Gpu;
use kairo_engine::session::editor::EditorSession;
use kairo_engine::session::live::LivePreviewSession;

uniffi::setup_scaffolding!();

/// Current JSON schema version for `Project` and `Settings` snapshots exchanged over FFI.
pub const SCHEMA_VERSION: u32 = 1;

/// Current FFI API version.
pub const API_VERSION: u32 = 1;

#[derive(Debug, thiserror::Error, uniffi::Error)]
pub enum KairoError {
    #[error("{message}")]
    Engine { message: String },
    #[error("Invalid JSON payload: {message}")]
    InvalidJson { message: String },
    #[error("Invalid argument: {message}")]
    InvalidArgument { message: String },
    #[error("Not found: {message}")]
    NotFound { message: String },
}

impl From<anyhow::Error> for KairoError {
    fn from(e: anyhow::Error) -> Self {
        KairoError::Engine { message: format!("{e:#}") }
    }
}

impl From<serde_json::Error> for KairoError {
    fn from(e: serde_json::Error) -> Self {
        KairoError::InvalidJson { message: e.to_string() }
    }
}

/// Shared Metal GPU instance so `KairoMetalSurface`, `EditorSession`, and
/// `LivePreviewSession` operate on the exact same `MTLDevice` and `MTLCommandQueue`.
pub(crate) fn shared_gpu() -> Result<Gpu, KairoError> {
    static GPU: OnceLock<Result<Gpu, String>> = OnceLock::new();
    match GPU.get_or_init(|| Gpu::headless().map_err(|e| format!("{e:#}"))) {
        Ok(gpu) => Ok(gpu.clone()),
        Err(msg) => Err(KairoError::Engine { message: msg.clone() }),
    }
}

static NEXT_SURFACE_ID: AtomicU64 = AtomicU64::new(1);

pub(crate) fn next_surface_id() -> u64 {
    NEXT_SURFACE_ID.fetch_add(1, Ordering::Relaxed)
}

pub(crate) fn editor_registry() -> &'static Mutex<HashMap<u64, Weak<Mutex<EditorSession>>>> {
    static REG: OnceLock<Mutex<HashMap<u64, Weak<Mutex<EditorSession>>>>> = OnceLock::new();
    REG.get_or_init(|| Mutex::new(HashMap::new()))
}

pub(crate) fn live_registry() -> &'static Mutex<HashMap<u64, Weak<Mutex<LivePreviewSession>>>> {
    static REG: OnceLock<Mutex<HashMap<u64, Weak<Mutex<LivePreviewSession>>>>> = OnceLock::new();
    REG.get_or_init(|| Mutex::new(HashMap::new()))
}

pub(crate) fn register_editor(session: &Arc<Mutex<EditorSession>>) -> u64 {
    let id = next_surface_id();
    let mut reg = editor_registry().lock().unwrap_or_else(|e| e.into_inner());
    reg.retain(|_, v| v.strong_count() > 0);
    reg.insert(id, Arc::downgrade(session));
    id
}

pub(crate) fn register_live(session: &Arc<Mutex<LivePreviewSession>>) -> u64 {
    let id = next_surface_id();
    let mut reg = live_registry().lock().unwrap_or_else(|e| e.into_inner());
    reg.retain(|_, v| v.strong_count() > 0);
    reg.insert(id, Arc::downgrade(session));
    id
}

pub use api::capture_targets::*;
pub use api::devices::*;
pub use api::editor::*;
pub use api::live_preview::*;
pub use api::recorder::*;
pub use api::runtime::*;
