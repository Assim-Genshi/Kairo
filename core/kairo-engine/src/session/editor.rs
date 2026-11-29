//! Headless editor controller: project state, undo/redo, playback + audio sync,
//! timeline mutations, mask exposure scanning, transcription, voice-over, and
//! background export — completely independent of any UI toolkit.

use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::thread::JoinHandle;
use std::time::{Duration, Instant};

use anyhow::Result;

use super::maskwatch::MaskWatch;
use super::player::AudioPreview;
use super::preview::PreviewRenderer;
use super::voiceover::VoiceRecorder;
use crate::engine::geom::{Rect, Vec2, v2};
use crate::export::{self, Job, Source, Stats};
use crate::exposure::Exposure;
use crate::project::Package;
use crate::project::model::{ExportSettings, Mask, Project, Slice, VoiceOver, Zoom};
use crate::project::recording::Recording;
use crate::render::Gpu;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Selection {
    None,
    Slice(u64),
    Zoom(u64),
    Layout(u64),
    Mask(u64),
}

pub struct ExportRun {
    progress: Arc<AtomicU64>,
    cancel: Arc<AtomicBool>,
    handle: Option<JoinHandle<Result<Stats>>>,
    pub output: PathBuf,
    pub started: Instant,
}

impl ExportRun {
    pub fn progress(&self) -> f64 {
        f64::from_bits(self.progress.load(Ordering::Relaxed))
    }

    pub fn cancel(&self) {
        self.cancel.store(true, Ordering::Relaxed);
    }
}

#[derive(Clone, Debug)]
pub enum ExportOutcome {
    Succeeded { output: PathBuf, stats: Stats },
    Failed(String),
}

#[derive(Clone, Copy, Debug, Default)]
pub struct TrackPeaks {
    pub system: Option<f32>,
    pub mic: Option<f32>,
}

impl TrackPeaks {
    pub fn silent(level: Option<f32>) -> bool {
        level.is_none_or(|p| p < crate::export::audio::SILENT_PEAK)
    }
}

pub fn silence_note(rec: &Recording, p: TrackPeaks) -> &'static str {
    match (rec.meta.mic.is_some(), rec.meta.system_audio.is_some()) {
        (false, false) => "This recording has no audio: system audio and the microphone were off.",
        (false, true) => "This recording is silent: the microphone was off and the Mac played nothing ScreenCaptureKit could capture.",
        (true, _) if p.mic.is_some() => "This recording is silent: the microphone only picked up silence (lid closed or muted input?).",
        _ => "This recording's audio couldn't be read.",
    }
}

#[derive(Clone, Debug)]
pub struct EditorTickSnapshot {
    pub playhead_ms: f64,
    pub duration_ms: f64,
    pub is_playing: bool,
    pub is_recording_voiceover: bool,
    pub voiceover_elapsed_s: f64,
    pub is_exporting: bool,
    pub export_progress: f64,
    pub export_outcome: Option<ExportOutcome>,
    pub is_transcribing: bool,
    pub transcribe_phase: u32,
    pub transcribe_permille: u32,
    pub exposures: Vec<Exposure>,
    pub mask_scan_busy: bool,
    pub can_undo: bool,
    pub can_redo: bool,
    pub status: Option<String>,
    pub project_changed: bool,
}

pub struct EditorSession {
    pub package: Package,
    pub project: Project,
    pub rec: Recording,
    pub preview: PreviewRenderer,
    pub audio: AudioPreview,
    pub playhead: f64,
    playing: Option<(Instant, f64)>,
    pub selection: Selection,
    undo: Vec<Project>,
    redo: Vec<Project>,
    last_commit: Option<Instant>,
    dirty_at: Option<Instant>,
    pub export_running: Option<ExportRun>,
    pub export_outcome: Option<ExportOutcome>,
    pub status: Option<String>,
    pub transcribing: Option<JoinHandle<Result<usize, String>>>,
    pub transcribe_progress: Arc<crate::whisper::Progress>,
    pub looping: bool,
    pub voice: Option<VoiceRecorder>,
    pub mask_watch: MaskWatch,
    peaks: Arc<Mutex<Option<TrackPeaks>>>,
    silence_noted: bool,
    project_changed_since_tick: bool,
}

impl Drop for EditorSession {
    fn drop(&mut self) {
        if self.voice.is_some() {
            self.stop_voiceover();
        }
        if self.dirty_at.is_some() {
            self.save();
        }
        self.mask_watch.cancel();
    }
}

impl EditorSession {
    pub fn open(path: &Path, gpu: Gpu) -> Result<Self> {
        let package = Package::new(path);
        let (project, rec) = package.load()?;
        if !package.project_file().exists() {
            package.save_project(&project)?;
        }
        let preview = PreviewRenderer::new(gpu, path.to_path_buf(), &project, &rec);
        let mask_watch = MaskWatch::new(package.rec(&rec.meta.screen.file));
        let mut audio = AudioPreview::new();
        audio.rebuild_now(&project, &rec, path);
        let peaks = Arc::new(Mutex::new(None));
        {
            let (peaks, meta, rd) = (peaks.clone(), rec.meta.clone(), package.recording_dir());
            std::thread::spawn(move || {
                let p = TrackPeaks {
                    system: crate::export::audio::track_peak(&rd, &meta.system_audio),
                    mic: crate::export::audio::track_peak(&rd, &meta.mic),
                };
                *peaks.lock().unwrap_or_else(|e| e.into_inner()) = Some(p);
            });
        }
        Ok(EditorSession {
            package,
            project,
            rec,
            preview,
            audio,
            playhead: 0.0,
            playing: None,
            selection: Selection::None,
            undo: vec![],
            redo: vec![],
            last_commit: None,
            dirty_at: None,
            export_running: None,
            export_outcome: None,
            status: None,
            transcribing: None,
            transcribe_progress: Default::default(),
            looping: false,
            voice: None,
            mask_watch,
            peaks,
            silence_noted: false,
            project_changed_since_tick: false,
        })
    }

    pub fn duration(&self) -> f64 {
        self.preview.scene.duration()
    }

    pub fn playhead_now(&self) -> f64 {
        self.playing.map_or(self.playhead, |(t0, from)| (from + t0.elapsed().as_secs_f64() * 1000.0).min(self.duration()))
    }

    pub fn is_playing(&self) -> bool {
        self.playing.is_some()
    }

    pub fn can_undo(&self) -> bool {
        !self.undo.is_empty()
    }

    pub fn can_redo(&self) -> bool {
        !self.redo.is_empty()
    }

    pub fn commit(&mut self, draft: Project, allow_coalesce: bool) {
        if draft == self.project {
            return;
        }
        let coalesce = allow_coalesce && self.last_commit.is_some_and(|t| t.elapsed() < Duration::from_millis(600));
        if !coalesce {
            self.undo.push(self.project.clone());
            if self.undo.len() > 200 {
                self.undo.remove(0);
            }
        }
        self.redo.clear();
        self.last_commit = Some(Instant::now());
        self.apply(draft);
    }

    fn apply(&mut self, mut p: Project) {
        let audio_changed = p.timeline.slices != self.project.timeline.slices
            || p.timeline.voiceovers != self.project.timeline.voiceovers
            || p.style.audio != self.project.style.audio;
        p.updated_ms = crate::recorder::now_ms();
        self.project = p;
        self.preview.set_project(&self.project, &self.rec);
        if audio_changed {
            self.audio.rebuild(&self.project, &self.rec, &self.package.root);
        }
        self.playhead = self.playhead.min(self.duration());
        self.dirty_at = Some(Instant::now());
        self.project_changed_since_tick = true;

        let tl = &self.project.timeline;
        let exists = match self.selection {
            Selection::None => true,
            Selection::Slice(id) => tl.slices.iter().any(|s| s.id == id),
            Selection::Zoom(id) => tl.zooms.iter().any(|z| z.id == id),
            Selection::Layout(id) => tl.layouts.iter().any(|l| l.id == id),
            Selection::Mask(id) => tl.masks.iter().any(|m| m.id == id),
        };
        if !exists {
            self.selection = Selection::None;
        }
    }

    pub fn undo(&mut self) {
        if let Some(p) = self.undo.pop() {
            self.redo.push(self.project.clone());
            self.last_commit = None;
            self.apply(p);
        }
    }

    pub fn redo(&mut self) {
        if let Some(p) = self.redo.pop() {
            self.undo.push(self.project.clone());
            self.last_commit = None;
            self.apply(p);
        }
    }

    pub fn edit(&mut self, f: impl FnOnce(&mut Project)) {
        let mut d = self.project.clone();
        f(&mut d);
        self.last_commit = None;
        self.commit(d, false);
    }

    pub fn save(&mut self) {
        if let Err(e) = self.package.save_project(&self.project) {
            self.status = Some(format!("Couldn't save: {e}"));
        }
        self.dirty_at = None;
    }

    pub fn play(&mut self) {
        if self.playing.is_some() {
            return;
        }
        if self.playhead >= self.duration() - 1.0 {
            self.playhead = 0.0;
        }
        self.playing = Some((Instant::now(), self.playhead));
        self.audio.play(self.playhead);
    }

    pub fn pause(&mut self) {
        if self.voice.is_some() {
            self.stop_voiceover();
            return;
        }
        if self.playing.is_some() {
            self.playhead = self.playhead_now();
            self.playing = None;
            self.audio.pause();
        }
    }

    pub fn toggle_play(&mut self) {
        if self.voice.is_some() || self.playing.is_some() {
            self.pause();
        } else {
            self.play();
        }
    }

    pub fn seek(&mut self, ms: f64) {
        if self.voice.is_some() {
            self.stop_voiceover();
        }
        self.playhead = ms.clamp(0.0, self.duration());
        if self.playing.is_some() {
            self.playing = Some((Instant::now(), self.playhead));
            self.audio.play(self.playhead);
        }
    }

    pub fn source_at_playhead(&self) -> f64 {
        self.preview.scene.map.to_source(self.playhead_now())
    }

    pub fn split(&mut self) {
        let src = self.source_at_playhead();
        let map = self.preview.scene.map.clone();
        self.edit(|p| {
            if p.timeline.slices.is_empty() {
                let id = p.timeline.new_id();
                p.timeline.slices.push(Slice { id, start: 0.0, end: map.source_end(), ..Default::default() });
            }
            crate::engine::typing::split_at(&mut p.timeline, src);
        });
    }

    pub fn add_zoom(&mut self) -> u64 {
        let src = self.source_at_playhead();
        let end_limit = self.rec.meta.duration_ms;
        let mut new_id = 0;
        self.edit(|p| {
            let id = p.timeline.new_id();
            new_id = id;
            let start = src.max(0.0);
            let end = (start + 2500.0).min(end_limit);
            p.timeline.zooms.push(Zoom { id, start, end, scale: p.style.default_zoom, ..Default::default() });
        });
        self.selection = Selection::Zoom(new_id);
        new_id
    }

    pub fn add_mask(&mut self) -> u64 {
        let src = self.source_at_playhead();
        let end_limit = self.rec.meta.duration_ms;
        let mut new_id = 0;
        self.edit(|p| {
            let id = p.timeline.new_id();
            new_id = id;
            let start = src.max(0.0);
            let end = (start + 3000.0).min(end_limit);
            p.timeline.masks.push(Mask { id, start, end, ..Default::default() });
        });
        self.selection = Selection::Mask(new_id);
        new_id
    }

    pub fn delete_selection(&mut self, sel: Selection) {
        self.edit(|p| match sel {
            Selection::Slice(id) => {
                if p.timeline.slices.len() > 1 {
                    p.timeline.slices.retain(|s| s.id != id);
                }
            }
            Selection::Zoom(id) => p.timeline.zooms.retain(|z| z.id != id),
            Selection::Layout(id) => p.timeline.layouts.retain(|l| l.id != id),
            Selection::Mask(id) => p.timeline.masks.retain(|m| m.id != id),
            Selection::None => {}
        });
        self.selection = Selection::None;
    }

    pub fn cut_exposure(&mut self, e: Exposure) -> bool {
        let duration = self.preview.scene.map.source_end();
        let pad = crate::exposure::CUT_PAD_MS;
        let mut cut = false;
        self.edit(|p| cut = crate::engine::typing::cut(&mut p.timeline, duration, e.start - pad, e.end + pad));
        self.status = Some(if cut {
            format!("Cut {:.1} s where masked content was visible", (e.end - e.start + 2.0 * pad) / 1000.0)
        } else {
            "Couldn't cut that part (it's the whole clip)".into()
        });
        if cut {
            self.selection = Selection::Mask(e.mask);
        }
        cut
    }

    pub fn start_transcription(&mut self, engine: crate::transcribe::Engine) {
        if self.transcribing.is_some() {
            return;
        }
        let pkg = self.package.clone();
        let progress = Arc::new(crate::whisper::Progress::default());
        self.transcribe_progress = progress.clone();
        self.transcribing = Some(std::thread::spawn(move || {
            objc2::rc::autoreleasepool(|_| crate::transcribe::transcribe_package(&pkg, engine, &progress)).map_err(|e| format!("{e:#}"))
        }));
    }

    pub fn start_voiceover(&mut self) -> Result<()> {
        if self.voice.is_some() {
            return Ok(());
        }
        if self.playing.is_some() {
            self.pause();
        }
        if self.playhead >= self.duration() - 100.0 {
            self.playhead = 0.0;
        }
        let ms = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map_or(0, |d| d.as_millis());
        let file = format!("voiceover-{ms}.m4a");
        let v = VoiceRecorder::start(&self.package.root, &file, self.source_at_playhead())?;
        self.voice = Some(v);
        self.looping = false;
        self.playing = Some((Instant::now(), self.playhead));
        self.status = Some("Recording voice-over…".into());
        Ok(())
    }

    pub fn stop_voiceover(&mut self) {
        let Some(v) = self.voice.take() else { return };
        let (file, start) = (v.file.clone(), v.start_source);
        let ms = v.stop();
        self.playing = None;
        self.audio.pause();
        if ms < 300.0 {
            let _ = std::fs::remove_file(self.package.rec(&file));
            self.status = Some("Voice-over too short; discarded".into());
            return;
        }
        self.edit(|p| {
            let id = p.timeline.new_id();
            p.timeline.voiceovers.push(VoiceOver { id, file, start, duration: ms, volume: 1.0 });
        });
        self.status = Some(format!("Added a {:.1} s voice-over", ms / 1000.0));
    }

    pub fn start_export(&mut self, settings: Option<ExportSettings>, output_override: Option<PathBuf>) -> PathBuf {
        let settings = settings.unwrap_or(self.project.export);
        let output = output_override.unwrap_or_else(|| export::default_output(&self.package.root, &settings));
        let job = Job {
            project: self.project.clone(),
            recording: self.rec.clone(),
            source: Source::Package(self.package.root.clone()),
            settings,
            output: output.clone(),
        };
        let progress = Arc::new(AtomicU64::new(0f64.to_bits()));
        let cancel = Arc::new(AtomicBool::new(false));
        let (p2, c2) = (progress.clone(), cancel.clone());
        let handle = std::thread::spawn(move || {
            objc2::rc::autoreleasepool(|_| export::run(&job, &mut |f| p2.store(f.to_bits(), Ordering::Relaxed), &c2))
        });
        self.export_outcome = None;
        self.export_running = Some(ExportRun { progress, cancel, handle: Some(handle), output: output.clone(), started: Instant::now() });
        output
    }

    pub fn cancel_export(&mut self) {
        if let Some(run) = &self.export_running {
            run.cancel();
        }
    }

    /// Map normalized preview coordinates `(0..1, 0..1)` into normalized recording coordinates `(0..1, 0..1)`.
    pub fn preview_to_recording(&self, norm_x: f64, norm_y: f64) -> Option<Vec2> {
        let f = self.preview.last_frame.as_ref()?;
        let out = v2(norm_x * f.size.x, norm_y * f.size.y);
        let p = self.preview.scene.output_to_screen(out, f.window.rect);
        let rec = self.preview.scene.sizes.recording;
        Some(v2((p.x / rec.x).clamp(0.0, 1.0), (p.y / rec.y).clamp(0.0, 1.0)))
    }

    /// Map normalized recording rect `(0..1)` into normalized preview rect `(0..1)`.
    pub fn recording_to_preview(&self, r: Rect) -> Option<Rect> {
        let f = self.preview.last_frame.as_ref()?;
        let rec = self.preview.scene.sizes.recording;
        let map = |x: f64, y: f64| {
            let o = self.preview.scene.screen_to_output(v2(x * rec.x, y * rec.y), f.window.rect);
            v2(o.x / f.size.x, o.y / f.size.y)
        };
        Some(Rect::from_points(map(r.x, r.y), map(r.x + r.w, r.y + r.h)))
    }

    pub fn tick(&mut self) -> EditorTickSnapshot {
        if let Some((t0, from)) = self.playing {
            self.playhead = from + t0.elapsed().as_secs_f64() * 1000.0;
            if self.playhead >= self.duration() && self.voice.is_some() {
                self.playhead = self.duration();
                self.stop_voiceover();
            } else if self.playhead >= self.duration() {
                if self.looping {
                    self.playhead = 0.0;
                    self.playing = Some((Instant::now(), 0.0));
                    self.audio.play(0.0);
                } else {
                    self.playhead = self.duration();
                    self.playing = None;
                    self.audio.pause();
                }
            }
        }
        if self.playing.is_some() {
            self.audio.sync(self.playhead);
        }
        self.audio.tick();
        if let Some(e) = self.audio.error.take() {
            self.status = Some(e);
        }
        if !self.silence_noted
            && let Some(p) = *self.peaks.lock().unwrap_or_else(|e| e.into_inner())
        {
            self.silence_noted = true;
            let added = !self.project.timeline.voiceovers.is_empty() || self.project.style.audio.music.is_some();
            if TrackPeaks::silent(p.system) && TrackPeaks::silent(p.mic) && !added {
                self.status = Some(silence_note(&self.rec, p).into());
            }
        }
        self.mask_watch.update(&self.project.timeline.masks);
        if self.dirty_at.is_some_and(|t| t.elapsed() > Duration::from_millis(800)) {
            self.save();
        }
        if let Some(run) = &mut self.export_running
            && run.handle.as_ref().is_some_and(|h| h.is_finished())
        {
            let r = run.handle.take().unwrap().join();
            let out = run.output.clone();
            self.export_outcome = Some(match r {
                Ok(Ok(stats)) => ExportOutcome::Succeeded { output: out, stats },
                Ok(Err(e)) => ExportOutcome::Failed(format!("{e:#}")),
                Err(_) => ExportOutcome::Failed("export crashed".into()),
            });
            self.export_running = None;
        }
        if self.transcribing.as_ref().is_some_and(|h| h.is_finished()) {
            match self.transcribing.take().unwrap().join() {
                Ok(Ok(n)) => {
                    if let Ok(r) = self.package.load_recording() {
                        self.rec = r;
                        self.preview.set_project(&self.project, &self.rec);
                        self.project_changed_since_tick = true;
                    }
                    self.status = Some(if n == 0 {
                        "No speech found in the microphone track".into()
                    } else {
                        format!("Transcribed {n} words")
                    });
                }
                Ok(Err(e)) => self.status = Some(format!("Transcription failed: {e}")),
                Err(_) => self.status = Some("Transcription crashed".into()),
            }
        }
        let project_changed = std::mem::take(&mut self.project_changed_since_tick);
        EditorTickSnapshot {
            playhead_ms: self.playhead_now(),
            duration_ms: self.duration(),
            is_playing: self.playing.is_some(),
            is_recording_voiceover: self.voice.is_some(),
            voiceover_elapsed_s: self.voice.as_ref().map_or(0.0, |v| v.elapsed()),
            is_exporting: self.export_running.is_some(),
            export_progress: self.export_running.as_ref().map_or(0.0, |r| r.progress()),
            export_outcome: self.export_outcome.clone(),
            is_transcribing: self.transcribing.is_some(),
            transcribe_phase: self.transcribe_progress.phase.load(Ordering::Relaxed),
            transcribe_permille: self.transcribe_progress.permille.load(Ordering::Relaxed),
            exposures: self.mask_watch.found.clone(),
            mask_scan_busy: self.mask_watch.busy(),
            can_undo: self.can_undo(),
            can_redo: self.can_redo(),
            status: self.status.take(),
            project_changed,
        }
    }
}
