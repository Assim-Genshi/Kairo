//! Editor controller handle exposed via UniFFI: project JSON sync, undo/redo,
//! playback + audio sync, timeline actions, captions, voiceover, export, and
//! normalized preview <-> recording coordinate transforms.

use std::path::PathBuf;
use std::sync::{Arc, Mutex};

use kairo_engine::engine::geom::Rect;
use kairo_engine::exposure::Exposure;
use kairo_engine::project::model::{ExportSettings, Project};
use kairo_engine::session::editor::{EditorSession, ExportOutcome, Selection};
use serde::{Deserialize, Serialize};

use crate::{KairoError, SCHEMA_VERSION, register_editor, shared_gpu};

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum SelectionDto {
    None,
    Slice { id: u64 },
    Zoom { id: u64 },
    Layout { id: u64 },
    Mask { id: u64 },
}

impl From<SelectionDto> for Selection {
    fn from(s: SelectionDto) -> Self {
        match s {
            SelectionDto::None => Selection::None,
            SelectionDto::Slice { id } => Selection::Slice(id),
            SelectionDto::Zoom { id } => Selection::Zoom(id),
            SelectionDto::Layout { id } => Selection::Layout(id),
            SelectionDto::Mask { id } => Selection::Mask(id),
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum TranscriptionEngineDto {
    AppleSpeech,
    WhisperBase,
    WhisperSmall,
    WhisperMedium,
}

impl From<TranscriptionEngineDto> for kairo_engine::transcribe::Engine {
    fn from(e: TranscriptionEngineDto) -> Self {
        use kairo_engine::transcribe::Engine;
        use kairo_engine::whisper::Model;
        match e {
            TranscriptionEngineDto::AppleSpeech => Engine::Apple,
            TranscriptionEngineDto::WhisperBase => Engine::Whisper(Model::Base),
            TranscriptionEngineDto::WhisperSmall => Engine::Whisper(Model::Small),
            TranscriptionEngineDto::WhisperMedium => Engine::Whisper(Model::Medium),
        }
    }
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct WhisperModelDto {
    pub engine: TranscriptionEngineDto,
    pub name: String,
    pub size_mb: u32,
    pub is_downloaded: bool,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct ExposureDto {
    pub mask_id: u64,
    pub start_source_ms: f64,
    pub end_source_ms: f64,
    pub start_playback_ms: f64,
    pub end_playback_ms: f64,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct ExportStatsDto {
    pub output_path: String,
    pub frames: u64,
    pub width: u32,
    pub height: u32,
    pub seconds: f64,
    pub video_seconds: f64,
    pub bytes: u64,
    pub speed_multiplier: f64,
}

#[derive(Clone, Debug, uniffi::Enum)]
pub enum ExportOutcomeDto {
    Succeeded { stats: ExportStatsDto },
    Failed { message: String },
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct EditorTickDto {
    pub playhead_ms: f64,
    pub duration_ms: f64,
    pub is_playing: bool,
    pub is_recording_voiceover: bool,
    pub voiceover_elapsed_s: f64,
    pub is_exporting: bool,
    pub export_progress: f64,
    pub export_outcome: Option<ExportOutcomeDto>,
    pub is_transcribing: bool,
    pub transcribe_phase: u32,
    pub transcribe_permille: u32,
    pub exposures: Vec<ExposureDto>,
    pub mask_scan_busy: bool,
    pub can_undo: bool,
    pub can_redo: bool,
    pub status: Option<String>,
    pub project_changed: bool,
}

#[derive(Clone, Copy, Debug, uniffi::Record)]
pub struct Point2D {
    pub x: f64,
    pub y: f64,
}

#[derive(Clone, Copy, Debug, uniffi::Record)]
pub struct RectDto {
    pub x: f64,
    pub y: f64,
    pub width: f64,
    pub height: f64,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct WallpaperDto {
    pub id: String,
    pub name: String,
}

#[derive(Clone, Copy, Debug, uniffi::Record)]
pub struct TimeMapLinkDto {
    pub pb_start: f64,
    pub pb_end: f64,
    pub src_start: f64,
    pub src_end: f64,
    pub speed: f64,
    pub slice_index: Option<u32>,
}

#[derive(Clone, Copy, Debug, uniffi::Record)]
pub struct TypingRangeDto {
    pub start_source_ms: f64,
    pub end_source_ms: f64,
}

#[derive(Clone, Copy, Debug, uniffi::Record)]
pub struct TrackPeaksDto {
    pub ready: bool,
    pub mic_silent: bool,
    pub system_silent: bool,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct ExportEstimateDto {
    pub render_width: u32,
    pub render_height: u32,
    pub output_width: u32,
    pub output_height: u32,
    pub duration_secs: f64,
    pub estimated_mb: f64,
    pub effective_codec: String,
    pub codec_upgraded_to_hevc: bool,
    pub encoder_downscaled: bool,
}

#[derive(Clone, Debug, uniffi::Record)]
pub struct CaptionLineDto {
    pub index: u32,
    pub start_ms: f64,
    pub end_ms: f64,
    pub text: String,
}

#[uniffi::export]
pub fn list_wallpapers() -> Vec<WallpaperDto> {
    kairo_engine::render::art::WALLPAPERS
        .iter()
        .map(|w| WallpaperDto { id: w.0.to_string(), name: w.1.to_string() })
        .collect()
}

#[uniffi::export]
pub fn render_wallpaper_thumbnail_png(id: String, width: u32, height: u32) -> Result<Vec<u8>, KairoError> {
    Ok(kairo_engine::session::devices::render_wallpaper_thumbnail_png(&id, width, height)?)
}

#[derive(Serialize, Deserialize)]
struct VersionedProjectEnvelope {
    schema_version: u32,
    data: Project,
}

#[uniffi::export]
pub fn whisper_models() -> Vec<WhisperModelDto> {
    use kairo_engine::whisper::Model;
    Model::ALL
        .into_iter()
        .map(|m| WhisperModelDto {
            engine: match m {
                Model::Base => TranscriptionEngineDto::WhisperBase,
                Model::Small => TranscriptionEngineDto::WhisperSmall,
                Model::Medium => TranscriptionEngineDto::WhisperMedium,
            },
            name: m.name().to_string(),
            size_mb: m.size_mb(),
            is_downloaded: m.is_downloaded(),
        })
        .collect()
}

#[derive(uniffi::Object)]
pub struct EditorHandle {
    session: Arc<Mutex<EditorSession>>,
    surface_id: u64,
}

#[uniffi::export]
impl EditorHandle {
    #[uniffi::constructor]
    pub fn open(package_path: String) -> Result<Self, KairoError> {
        let gpu = shared_gpu()?;
        let session = EditorSession::open(&PathBuf::from(package_path), gpu)?;
        let session = Arc::new(Mutex::new(session));
        let surface_id = register_editor(&session);
        Ok(EditorHandle { session, surface_id })
    }

    /// Pass this ID to `kairo_metal_surface_render_editor` from Swift's `KairoMetalView`.
    pub fn surface_id(&self) -> u64 {
        self.surface_id
    }

    /// Returns `{ "schema_version": 1, "data": <Project> }`.
    pub fn project_json(&self) -> Result<String, KairoError> {
        let ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        let env = VersionedProjectEnvelope { schema_version: SCHEMA_VERSION, data: ed.project.clone() };
        Ok(serde_json::to_string(&env)?)
    }

    /// Returns the read-only recording metadata (`RecordingMeta` + transcript words) as JSON.
    pub fn recording_json(&self) -> Result<String, KairoError> {
        #[derive(Serialize)]
        struct RecordingSummary<'a> {
            meta: &'a kairo_engine::project::recording::RecordingMeta,
            transcript: &'a [kairo_engine::project::recording::Word],
            has_mouse: bool,
            key_count: usize,
        }
        let ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        let summary = RecordingSummary {
            meta: &ed.rec.meta,
            transcript: &ed.rec.transcript,
            has_mouse: !ed.rec.mouse.is_empty(),
            key_count: ed.rec.keys.len(),
        };
        Ok(serde_json::to_string(&summary)?)
    }

    /// Commit an edited `Project` JSON (either versioned envelope or raw `Project`).
    /// Pass `coalesce = true` while dragging sliders so rapid updates fold into one undo step.
    pub fn commit_project_json(&self, json: String, coalesce: bool) -> Result<(), KairoError> {
        self.commit_project_json_with_options(json, coalesce, true)
    }

    /// Commit an edited `Project` JSON with optional deferred audio rebuild (set `rebuild_audio = false`
    /// while actively dragging clip edges, then call `flush_audio_rebuild()` on drag end).
    pub fn commit_project_json_with_options(&self, json: String, coalesce: bool, rebuild_audio: bool) -> Result<(), KairoError> {
        let project: Project = if let Ok(env) = serde_json::from_str::<VersionedProjectEnvelope>(&json) {
            if env.schema_version != SCHEMA_VERSION {
                return Err(KairoError::InvalidArgument {
                    message: format!("project schema version mismatch: expected {SCHEMA_VERSION}, got {}", env.schema_version),
                });
            }
            env.data
        } else {
            serde_json::from_str(&json)?
        };
        let mut ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        ed.commit_with_options(project, coalesce, rebuild_audio);
        Ok(())
    }

    pub fn flush_audio_rebuild(&self) {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).flush_audio_rebuild();
    }

    pub fn time_map_links(&self) -> Vec<TimeMapLinkDto> {
        self.session
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .time_map_links()
            .into_iter()
            .map(|l| TimeMapLinkDto {
                pb_start: l.pb_start,
                pb_end: l.pb_end,
                src_start: l.src_start,
                src_end: l.src_end,
                speed: l.speed,
                slice_index: (l.slice != usize::MAX).then_some(l.slice as u32),
            })
            .collect()
    }

    pub fn ensure_slices(&self) -> bool {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).ensure_slices()
    }

    /// Import an external asset (e.g. wallpaper image or music track) into the `.glide` package.
    pub fn import_asset(&self, source_path: String, stem: String) -> Result<String, KairoError> {
        let ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        Ok(ed.package.import_asset(&PathBuf::from(source_path), &stem)?)
    }

    pub fn undo(&self) {
        let mut ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        ed.undo();
    }

    pub fn redo(&self) {
        let mut ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        ed.redo();
    }

    pub fn can_undo(&self) -> bool {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).can_undo()
    }

    pub fn can_redo(&self) -> bool {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).can_redo()
    }

    pub fn save_now(&self) {
        let mut ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        ed.save();
    }

    /// Persist the low-quality first-frame preview (`preview.jpg`) if dirty or missing.
    pub fn save_preview_thumbnail(&self) {
        let mut ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        ed.save_preview_thumbnail();
    }

    pub fn play(&self) {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).play();
    }

    pub fn pause(&self) {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).pause();
    }

    pub fn toggle_play(&self) {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).toggle_play();
    }

    pub fn seek_ms(&self, ms: f64) {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).seek(ms);
    }

    pub fn set_looping(&self, looping: bool) {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).looping = looping;
    }

    pub fn duration_ms(&self) -> f64 {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).duration()
    }

    pub fn playhead_ms(&self) -> f64 {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).playhead_now()
    }

    pub fn output_aspect(&self) -> f32 {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).preview.output_aspect()
    }

    pub fn split_at_playhead(&self) {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).split();
    }

    pub fn add_zoom_at_playhead(&self) -> u64 {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).add_zoom()
    }

    pub fn add_mask_at_playhead(&self) -> u64 {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).add_mask()
    }

    pub fn add_layout_at_playhead(&self) -> u64 {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).add_layout()
    }

    pub fn pick_zoom_target(&self, zoom_id: u64, norm_x: f64, norm_y: f64) {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).pick_zoom_target(zoom_id, norm_x, norm_y);
    }

    pub fn regenerate_auto_zooms(&self) -> u32 {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).regenerate_auto_zooms() as u32
    }

    pub fn typing_ranges(&self) -> Vec<TypingRangeDto> {
        self.session
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .typing_ranges()
            .into_iter()
            .map(|(start_source_ms, end_source_ms)| TypingRangeDto { start_source_ms, end_source_ms })
            .collect()
    }

    pub fn speed_up_typing(&self, speed: f64) -> u32 {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).speed_up_typing(speed) as u32
    }

    pub fn caption_lines(&self) -> Vec<CaptionLineDto> {
        let ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        kairo_engine::engine::captions::lines(&ed.rec.transcript)
            .into_iter()
            .enumerate()
            .map(|(i, line)| CaptionLineDto {
                index: i as u32,
                start_ms: line.start,
                end_ms: line.end,
                text: line.text(),
            })
            .collect()
    }

    pub fn edit_caption_line(&self, line_index: u32, new_text: String) -> Result<(), KairoError> {
        self.session
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .edit_caption_line(line_index as usize, &new_text)?;
        Ok(())
    }

    pub fn apply_preset(&self, name: String) -> Result<(), KairoError> {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).apply_preset(&name)?;
        Ok(())
    }

    pub fn estimate_export(&self, settings_json: Option<String>) -> Result<ExportEstimateDto, KairoError> {
        let settings = match settings_json {
            Some(ref s) if !s.trim().is_empty() => Some(serde_json::from_str::<ExportSettings>(s)?),
            _ => None,
        };
        let est = self.session.lock().unwrap_or_else(|e| e.into_inner()).estimate_export(settings);
        let codec_name = match est.effective_codec {
            kairo_engine::project::model::Codec::H264 => "h264",
            kairo_engine::project::model::Codec::Hevc => "hevc",
            kairo_engine::project::model::Codec::Prores => "prores",
        };
        Ok(ExportEstimateDto {
            render_width: est.render_width,
            render_height: est.render_height,
            output_width: est.output_width,
            output_height: est.output_height,
            duration_secs: est.duration_secs,
            estimated_mb: est.estimated_mb,
            effective_codec: codec_name.into(),
            codec_upgraded_to_hevc: est.codec_upgraded_to_hevc,
            encoder_downscaled: est.encoder_downscaled,
        })
    }

    pub fn track_peaks(&self) -> TrackPeaksDto {
        use kairo_engine::session::editor::TrackPeaks;
        let peaks = self.session.lock().unwrap_or_else(|e| e.into_inner()).track_peaks();
        match peaks {
            Some(p) => TrackPeaksDto {
                ready: true,
                mic_silent: TrackPeaks::silent(p.mic),
                system_silent: TrackPeaks::silent(p.system),
            },
            None => TrackPeaksDto { ready: false, mic_silent: false, system_silent: false },
        }
    }

    pub fn delete_selection(&self, selection: SelectionDto) {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).delete_selection(selection.into());
    }

    pub fn cut_exposure(&self, mask_id: u64, start_source_ms: f64, end_source_ms: f64) -> bool {
        let mut ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        ed.cut_exposure(Exposure { mask: mask_id, start: start_source_ms, end: end_source_ms })
    }

    pub fn start_transcription(&self, engine: TranscriptionEngineDto) {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).start_transcription(engine.into());
    }

    pub fn start_voiceover(&self) -> Result<(), KairoError> {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).start_voiceover()?;
        Ok(())
    }

    pub fn stop_voiceover(&self) {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).stop_voiceover();
    }

    pub fn start_export(&self, settings_json: Option<String>, output_path: Option<String>) -> Result<String, KairoError> {
        let settings = match settings_json {
            Some(ref s) if !s.trim().is_empty() => Some(serde_json::from_str::<ExportSettings>(s)?),
            _ => None,
        };
        let mut ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        let out = ed.start_export(settings, output_path.map(PathBuf::from));
        Ok(out.to_string_lossy().into_owned())
    }

    pub fn cancel_export(&self) {
        self.session.lock().unwrap_or_else(|e| e.into_inner()).cancel_export();
    }

    /// Render a frame offscreen and return raw RGBA8 bytes (useful for thumbnails/tests).
    pub fn render_frame_rgba(&self, playback_ms: f64, width: u32, height: u32) -> Result<Vec<u8>, KairoError> {
        let mut ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        ed.preview.draw(playback_ms, (width.max(16), height.max(16)));
        let (_, _, rgba) = ed
            .preview
            .read_pixels()
            .ok_or_else(|| KairoError::Engine { message: "failed to read preview pixels".into() })?;
        Ok(rgba)
    }

    pub fn preview_to_recording(&self, norm_x: f64, norm_y: f64) -> Option<Point2D> {
        let mut ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        ed.preview_to_recording(norm_x, norm_y).map(|p| Point2D { x: p.x, y: p.y })
    }

    pub fn recording_to_preview(&self, rect: RectDto) -> Option<RectDto> {
        let mut ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        ed.recording_to_preview(Rect::new(rect.x, rect.y, rect.width, rect.height))
            .map(|r| RectDto { x: r.x, y: r.y, width: r.w, height: r.h })
    }

    pub fn tick(&self) -> EditorTickDto {
        let mut ed = self.session.lock().unwrap_or_else(|e| e.into_inner());
        let snap = ed.tick();
        let map = &ed.preview.scene.map;
        let exposures = snap
            .exposures
            .into_iter()
            .filter_map(|e| {
                let a = map.to_playback_nearest(e.start);
                let b = map.to_playback_nearest(e.end);
                (b - a >= 1.0).then_some(ExposureDto {
                    mask_id: e.mask,
                    start_source_ms: e.start,
                    end_source_ms: e.end,
                    start_playback_ms: a,
                    end_playback_ms: b,
                })
            })
            .collect();
        let export_outcome = snap.export_outcome.map(|o| match o {
            ExportOutcome::Succeeded { output, stats } => ExportOutcomeDto::Succeeded {
                stats: ExportStatsDto {
                    output_path: output.to_string_lossy().into_owned(),
                    frames: stats.frames,
                    width: stats.width,
                    height: stats.height,
                    seconds: stats.seconds,
                    video_seconds: stats.video_seconds,
                    bytes: stats.bytes,
                    speed_multiplier: stats.speed(),
                },
            },
            ExportOutcome::Failed(message) => ExportOutcomeDto::Failed { message },
        });
        EditorTickDto {
            playhead_ms: snap.playhead_ms,
            duration_ms: snap.duration_ms,
            is_playing: snap.is_playing,
            is_recording_voiceover: snap.is_recording_voiceover,
            voiceover_elapsed_s: snap.voiceover_elapsed_s,
            is_exporting: snap.is_exporting,
            export_progress: snap.export_progress,
            export_outcome,
            is_transcribing: snap.is_transcribing,
            transcribe_phase: snap.transcribe_phase,
            transcribe_permille: snap.transcribe_permille,
            exposures,
            mask_scan_busy: snap.mask_scan_busy,
            can_undo: snap.can_undo,
            can_redo: snap.can_redo,
            status: snap.status,
            project_changed: snap.project_changed,
        }
    }
}
