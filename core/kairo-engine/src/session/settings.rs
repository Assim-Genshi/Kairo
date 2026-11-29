//! Persisted recording and app preferences (`settings.json`).

use std::path::PathBuf;

use serde::{Deserialize, Serialize};

use crate::project;

pub const KEY_R: u32 = 15; // kVK_ANSI_R
pub const KEY_P: u32 = 35; // kVK_ANSI_P
pub const CMD: u32 = 1 << 8;
pub const SHIFT: u32 = 1 << 9;
pub const OPTION: u32 = 1 << 11;
pub const CONTROL: u32 = 1 << 12;

/// A key combination: macOS virtual key code + Carbon modifier flags.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct Combo {
    pub key: u32,
    pub mods: u32,
}

impl Combo {
    pub const fn new(key: u32, mods: u32) -> Self {
        Combo { key, mods }
    }
}

#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "kebab-case")]
pub enum SourceKind {
    #[default]
    Display,
    Window,
    Area,
    /// A USB-connected iPhone or iPad.
    Device,
}

/// Global shortcuts (`None` = unbound).
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Hotkeys {
    pub record: Option<Combo>,
    pub pause: Option<Combo>,
    pub cancel: Option<Combo>,
}

impl Default for Hotkeys {
    fn default() -> Self {
        Hotkeys {
            record: Some(Combo::new(KEY_R, CMD | SHIFT | OPTION)),
            pause: Some(Combo::new(KEY_P, CMD | SHIFT | OPTION)),
            cancel: None,
        }
    }
}

/// Recording preferences, persisted between launches.
#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Settings {
    pub source: SourceKind,
    pub display: u32,
    pub window: Option<u32>,
    /// The chosen window's "App — Title", to re-match it after relaunch.
    pub window_label: Option<String>,
    /// Area as x, y, w, h in display points.
    pub area: [f64; 4],
    pub system_audio: bool,
    pub mic: bool,
    pub mic_id: Option<String>,
    pub camera: bool,
    pub camera_id: Option<String>,
    pub camera_style: crate::project::model::CameraStyle,
    pub keys: bool,
    pub countdown: bool,
    pub fps: u32,
    pub projects_dir: Option<PathBuf>,
    pub hide_desktop_icons: bool,
    pub hide_dock: bool,
    pub hotkeys: Hotkeys,
    /// iPhone/iPad unique id.
    pub ios_device: Option<String>,
    /// Window sizes (points) saved from the Resize menu.
    pub window_sizes: Vec<(u32, u32)>,
}

impl Default for Settings {
    fn default() -> Self {
        Settings {
            source: SourceKind::Display,
            display: 0,
            window: None,
            window_label: None,
            area: [200.0, 150.0, 1280.0, 720.0],
            system_audio: true,
            mic: false,
            mic_id: None,
            camera: false,
            camera_id: None,
            camera_style: crate::project::model::CameraStyle { mirror: true, ..Default::default() },
            keys: true,
            countdown: true,
            fps: if crate::hw::light() { 30 } else { 60 },
            projects_dir: None,
            hide_desktop_icons: false,
            hide_dock: false,
            hotkeys: Hotkeys::default(),
            ios_device: None,
            window_sizes: vec![],
        }
    }
}

pub fn settings_path() -> PathBuf {
    let home = std::env::var_os("HOME").map(PathBuf::from).unwrap_or_default();
    home.join("Library/Application Support/Kairo/settings.json")
}

impl Settings {
    pub fn load() -> Self {
        project::read_json(&settings_path()).unwrap_or_default()
    }

    pub fn save(&self) -> anyhow::Result<()> {
        let p = settings_path();
        if let Some(parent) = p.parent() {
            std::fs::create_dir_all(parent)?;
        }
        project::write_json(&p, self)
    }

    pub fn dir(&self) -> PathBuf {
        self.projects_dir.clone().unwrap_or_else(project::projects_dir)
    }

    /// Keep the chosen window when its id changes: re-match by app+title, then app.
    pub fn resolve_window(&mut self, dev: &super::devices::Devices) -> bool {
        let Some(id) = self.window else { return false };
        if let Some(w) = dev.windows.iter().find(|w| w.id == id) {
            if self.window_label.as_ref() == Some(&w.label) {
                return false;
            }
            self.window_label = Some(w.label.clone());
            return true;
        }
        if dev.windows.is_empty() {
            return false;
        }
        let found = self.window_label.as_deref().and_then(|label| {
            let app = label.split(" — ").next().unwrap_or(label);
            dev.windows
                .iter()
                .find(|w| w.label == label)
                .or_else(|| dev.windows.iter().find(|w| w.label.split(" — ").next() == Some(app)))
        });
        self.window = found.map(|w| w.id);
        self.window_label = found.map(|w| w.label.clone());
        true
    }
}
