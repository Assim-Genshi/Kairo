import AppKit
import Foundation
import Observation
import KairoKit

/// Observable main-actor state and action controller backing a Kairo Editor window.
/// Coordinates typed `KairoProject` mutations with Rust's `EditorHandle`, live 60fps Metal preview,
/// multi-track timeline coordinates, audio/caption/voiceover tasks, presets, and export.
@Observable
@MainActor
public final class EditorModel {
    public let packagePath: String
    public private(set) var surfaceId: UInt64
    public private(set) var isLoadingProject: Bool = false
    @ObservationIgnored public let clipThumbnailLoader: TimelineClipThumbnailLoader

    public var project: KairoProject
    public private(set) var recording: KairoRecordingSummary
    public private(set) var timeMapLinks: [TimeMapLinkDto] = []
    public private(set) var outputAspectRatio: CGFloat = 16.0 / 9.0

    public var playheadMs: Double = 0
    public private(set) var durationMs: Double = 0
    public private(set) var isPlaying: Bool = false
    public var isLooping: Bool = false
    public private(set) var canUndo: Bool = false
    public private(set) var canRedo: Bool = false
    public private(set) var renderRevision: UInt64 = 0
    public private(set) var previewThumbnail: NSImage?
    public private(set) var hasRenderedLivePreview: Bool = false

    public var selection: EditorSelection = .none {
        didSet {
            if selection != oldValue, !selection.isNone {
                isCropMode = false
            }
        }
    }
    public var activeTab: EditorSidebarTab = .canvas
    public var isCropMode: Bool = false {
        didSet {
            if isCropMode {
                isCommandBarPresented = false
            }
        }
    }
    public var timelineZoom: Double = 1.0
    public var isFreshRecording: Bool
    public var showExportSheet: Bool = false {
        didSet {
            if showExportSheet {
                isCommandBarPresented = false
            }
        }
    }
    public var isCommandBarPresented: Bool = false

    public func toggleCommandBar() {
        isCommandBarPresented.toggle()
    }

    public private(set) var statusMessage: String?
    public private(set) var exposures: [ExposureDto] = []
    public private(set) var dismissedExposureKeys: Set<String> = []
    public private(set) var isMaskScanning: Bool = false
    public private(set) var isTranscribing: Bool = false
    public private(set) var transcribePhase: UInt32 = 0
    public private(set) var transcribePermille: UInt32 = 0
    public private(set) var captionLines: [CaptionLineDto] = []
    public private(set) var typingRanges: [TypingRangeDto] = []
    public private(set) var trackPeaks: TrackPeaksDto = TrackPeaksDto(ready: false, micSilent: false, systemSilent: false)
    public private(set) var isRecordingVoiceOver: Bool = false
    public private(set) var voiceOverElapsedSeconds: Double = 0
    public private(set) var presets: [PresetDto] = []
    public private(set) var whisperModels: [WhisperModelDto] = []
    public private(set) var exportState: EditorExportState = .idle
    public private(set) var exportEstimate: ExportEstimateDto?
    public private(set) var activeCustomImageURL: URL?

    @ObservationIgnored private var handle: EditorHandle?
    @ObservationIgnored private var openTask: Task<Void, Never>?
    @ObservationIgnored private var tickTask: Task<Void, Never>?
    @ObservationIgnored private var statusDismissTask: Task<Void, Never>?
    @ObservationIgnored private var isShutDown: Bool = false
    @ObservationIgnored private var awaitingExportCancel: Bool = false
    @ObservationIgnored private var ignoreExportOutcomeUntilNextStart: Bool = false
    @ObservationIgnored private var copyOnExportFinish: Bool = false
    @ObservationIgnored private var lastExportStartedAt: Date = Date()
    @ObservationIgnored private var lastExportOutputPath: String = ""

    private struct LoadedEditorSnapshot: @unchecked Sendable {
        let handle: EditorHandle
        let surfaceId: UInt64
        let project: KairoProject
        let recording: KairoRecordingSummary
        let durationMs: Double
        let playheadMs: Double
        let canUndo: Bool
        let canRedo: Bool
        let timeMapLinks: [TimeMapLinkDto]
        let outputAspectRatio: CGFloat
        let captionLines: [CaptionLineDto]
        let typingRanges: [TypingRangeDto]
        let trackPeaks: TrackPeaksDto
        let presets: [PresetDto]
        let whisperModels: [WhisperModelDto]
        let exportEstimate: ExportEstimateDto?
    }

    public init(packagePath: String, isFreshRecording: Bool = false) throws {
        let handle = try EditorHandle.open(packagePath: packagePath)
        let project = try handle.loadProject()
        let recording = try handle.loadRecordingSummary()

        self.packagePath = packagePath
        self.handle = handle
        self.surfaceId = handle.surfaceId()
        self.isLoadingProject = false
        self.project = project
        self.recording = recording
        self.clipThumbnailLoader = TimelineClipThumbnailLoader(
            packagePath: packagePath,
            screenFile: recording.meta.screen.file,
            screenOffsetMs: recording.meta.screen.offsetMs
        )
        self.isFreshRecording = isFreshRecording

        self.durationMs = max(1, handle.durationMs())
        self.playheadMs = handle.playheadMs()
        self.canUndo = handle.canUndo()
        self.canRedo = handle.canRedo()
        self.timeMapLinks = handle.timeMapLinks()
        self.outputAspectRatio = Self.safeAspect(handle.outputAspect())
        self.captionLines = handle.captionLines()
        self.typingRanges = handle.typingRanges()
        self.trackPeaks = handle.trackPeaks()
        self.presets = KairoClient.presets()
        self.whisperModels = KairoClient.whisperModels()
        self.exportEstimate = try? handle.estimateExport(project.export)
        self.previewThumbnail = Self.loadStoredPreviewThumbnail(packagePath: packagePath)

        EditorWallpaperCatalog.shared.ensureLoaded()
        if self.previewThumbnail == nil {
            loadFallbackPreviewThumbnail()
        }
        startTickLoop()
    }

    /// Creates an editor model immediately from lightweight on-disk metadata and stored `preview.jpg`,
    /// then opens the Rust engine, decoders, and Metal pipeline off the main thread so the Editor window
    /// presents without blocking the UI.
    public init(
        openingAsync packagePath: String,
        isFreshRecording: Bool = false,
        onLoadFailed: (@MainActor (Error) -> Void)? = nil
    ) {
        let fallbackName = URL(fileURLWithPath: packagePath)
            .deletingPathExtension()
            .lastPathComponent
        let initialProject = Self.loadLightweightProject(packagePath: packagePath)
            ?? KairoProject(name: fallbackName.isEmpty ? "Untitled" : fallbackName)
        let initialMeta = Self.loadLightweightRecordingMeta(packagePath: packagePath)
            ?? KairoRecordingMeta()
        let storedPreview = Self.loadStoredPreviewThumbnail(packagePath: packagePath)

        self.packagePath = packagePath
        self.handle = nil
        self.surfaceId = 0
        self.isLoadingProject = true
        self.project = initialProject
        self.recording = KairoRecordingSummary(
            meta: initialMeta,
            transcript: [],
            hasMouse: false,
            keyCount: 0
        )
        self.clipThumbnailLoader = TimelineClipThumbnailLoader(
            packagePath: packagePath,
            screenFile: initialMeta.screen.file.isEmpty ? "screen.mov" : initialMeta.screen.file,
            screenOffsetMs: initialMeta.screen.offsetMs
        )
        self.isFreshRecording = isFreshRecording
        self.durationMs = max(1, initialMeta.durationMs)
        self.outputAspectRatio = Self.initialAspectRatio(
            project: initialProject,
            meta: initialMeta,
            preview: storedPreview
        )
        self.previewThumbnail = storedPreview

        startAsyncOpen(onLoadFailed: onLoadFailed)
    }

    private func startAsyncOpen(onLoadFailed: (@MainActor (Error) -> Void)?) {
        let path = packagePath
        openTask?.cancel()
        openTask = Task.detached(priority: .userInitiated) { [weak self] in
            do {
                let handle = try EditorHandle.open(packagePath: path)
                if Task.isCancelled {
                    handle.pause()
                    return
                }
                let project = try handle.loadProject()
                let recording = try handle.loadRecordingSummary()
                let snapshot = LoadedEditorSnapshot(
                    handle: handle,
                    surfaceId: handle.surfaceId(),
                    project: project,
                    recording: recording,
                    durationMs: max(1, handle.durationMs()),
                    playheadMs: handle.playheadMs(),
                    canUndo: handle.canUndo(),
                    canRedo: handle.canRedo(),
                    timeMapLinks: handle.timeMapLinks(),
                    outputAspectRatio: Self.safeAspect(handle.outputAspect()),
                    captionLines: handle.captionLines(),
                    typingRanges: handle.typingRanges(),
                    trackPeaks: handle.trackPeaks(),
                    presets: KairoClient.presets(),
                    whisperModels: KairoClient.whisperModels(),
                    exportEstimate: try? handle.estimateExport(project.export)
                )
                await MainActor.run { [weak self] in
                    guard let self, !self.isShutDown, !Task.isCancelled else {
                        snapshot.handle.pause()
                        return
                    }
                    self.applyLoadedSnapshot(snapshot)
                }
            } catch is CancellationError {
                return
            } catch {
                await MainActor.run { [weak self] in
                    guard let self, !self.isShutDown, !Task.isCancelled else { return }
                    self.isLoadingProject = false
                    self.openTask = nil
                    onLoadFailed?(error)
                }
            }
        }
    }

    private func applyLoadedSnapshot(_ snapshot: LoadedEditorSnapshot) {
        handle = snapshot.handle
        surfaceId = snapshot.surfaceId
        project = snapshot.project
        recording = snapshot.recording
        durationMs = snapshot.durationMs
        playheadMs = snapshot.playheadMs
        canUndo = snapshot.canUndo
        canRedo = snapshot.canRedo
        timeMapLinks = snapshot.timeMapLinks
        outputAspectRatio = snapshot.outputAspectRatio
        captionLines = snapshot.captionLines
        typingRanges = snapshot.typingRanges
        trackPeaks = snapshot.trackPeaks
        presets = snapshot.presets
        whisperModels = snapshot.whisperModels
        exportEstimate = snapshot.exportEstimate
        isLoadingProject = false
        openTask = nil
        bumpRender()

        EditorWallpaperCatalog.shared.ensureLoaded()
        if previewThumbnail == nil {
            loadFallbackPreviewThumbnail()
        }
        startTickLoop()
    }

    private static func loadLightweightProject(packagePath: String) -> KairoProject? {
        let url = URL(fileURLWithPath: packagePath, isDirectory: true)
            .appendingPathComponent("project.json")
        guard let data = try? Data(contentsOf: url), !data.isEmpty else { return nil }
        return try? JSONDecoder().decode(KairoProject.self, from: data)
    }

    private static func loadLightweightRecordingMeta(packagePath: String) -> KairoRecordingMeta? {
        let url = URL(fileURLWithPath: packagePath, isDirectory: true)
            .appendingPathComponent("recording", isDirectory: true)
            .appendingPathComponent("meta.json")
        guard let data = try? Data(contentsOf: url), !data.isEmpty else { return nil }
        return try? JSONDecoder().decode(KairoRecordingMeta.self, from: data)
    }

    private static func initialAspectRatio(
        project: KairoProject,
        meta: KairoRecordingMeta,
        preview: NSImage?
    ) -> CGFloat {
        if let ratio = project.style.aspect.numericRatio {
            return safeAspect(Float(ratio))
        }
        if let preview, preview.size.height > 0 {
            return safeAspect(Float(preview.size.width / preview.size.height))
        }
        if meta.screen.width > 0, meta.screen.height > 0 {
            return safeAspect(Float(meta.screen.width) / Float(meta.screen.height))
        }
        return 16.0 / 9.0
    }

    public func markLivePreviewRendered() {
        if !hasRenderedLivePreview {
            hasRenderedLivePreview = true
        }
    }

    private static func loadStoredPreviewThumbnail(packagePath: String) -> NSImage? {
        let previewURL = KairoClient.projectPreviewURL(for: packagePath)
        guard let data = try? Data(contentsOf: previewURL), !data.isEmpty else {
            return nil
        }
        return NSImage(data: data)
    }

    private func loadFallbackPreviewThumbnail() {
        let path = packagePath
        Task.detached(priority: .userInitiated) {
            let bytes = try? KairoClient.projectThumbnailPng(path: path, maxWidth: 640)
            await MainActor.run { [weak self] in
                guard let self, self.previewThumbnail == nil, let bytes, let image = NSImage(data: bytes) else {
                    return
                }
                self.previewThumbnail = image
            }
        }
    }

    public func shutdown() {
        isShutDown = true
        openTask?.cancel()
        openTask = nil
        tickTask?.cancel()
        tickTask = nil
        statusDismissTask?.cancel()
        statusDismissTask = nil
        let thumbnailLoader = clipThumbnailLoader
        Task { await thumbnailLoader.cancelAll() }
        guard let handle else { return }
        if isRecordingVoiceOver {
            handle.stopVoiceover()
            isRecordingVoiceOver = false
        }
        handle.pause()
        handle.savePreviewThumbnail()
        handle.saveNow()
    }

    /// Reads the live Rust playhead directly for 60fps `CADisplayLink` Metal rendering
    /// without triggering SwiftUI observation invalidation.
    public func livePlayheadMs() -> Double {
        handle?.playheadMs() ?? playheadMs
    }

    public var windowTitle: String {
        let trimmed = project.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? URL(fileURLWithPath: packagePath).deletingPathExtension().lastPathComponent : trimmed
    }

    public var sourceDurationMs: Double {
        max(1, recording.meta.durationMs)
    }

    // MARK: - Selection Lookups

    public var selectedSlice: KairoSlice? {
        guard case .slice(let id) = selection else { return nil }
        return project.timeline.slices.first { $0.id == id }
    }

    public var selectedCutSeamSlice: KairoSlice? {
        guard case .cutSeam(let id) = selection else { return nil }
        return project.timeline.slices.first { $0.id == id }
    }

    public var selectedZoom: KairoZoom? {
        guard case .zoom(let id) = selection else { return nil }
        return project.timeline.zooms.first { $0.id == id }
    }

    public var selectedMask: KairoMask? {
        guard case .mask(let id) = selection else { return nil }
        return project.timeline.masks.first { $0.id == id }
    }

    public var selectedLayout: KairoLayoutRange? {
        guard case .layout(let id) = selection else { return nil }
        return project.timeline.layouts.first { $0.id == id }
    }

    public var selectedVoiceOver: KairoVoiceOver? {
        guard case .voiceOver(let id) = selection else { return nil }
        return project.timeline.voiceovers.first { $0.id == id }
    }

    // MARK: - Project Mutations

    /// Applies an edit to the typed `KairoProject`, commits it to Rust, and triggers an immediate Metal redraw.
    public func mutateProject(
        coalesce: Bool = false,
        rebuildAudio: Bool = true,
        _ transform: (inout KairoProject) -> Void
    ) {
        guard let handle else { return }
        var draft = project
        transform(&draft)
        guard draft != project else { return }
        project = draft
        do {
            try handle.commitProject(draft, coalesce: coalesce, rebuildAudio: rebuildAudio)
            syncPostMutationMetadata()
        } catch {
            postStatus("Could not apply change: \(error.localizedDescription)")
        }
    }

    /// Rebuilds the mixed audio buffer after deferred timeline or audio drags complete.
    public func flushAudioRebuild() {
        handle?.flushAudioRebuild()
    }

    /// Materializes the implicit full-recording slice before trimming an un-split project.
    @discardableResult
    public func ensureSlicesMaterialized() -> Bool {
        guard let handle else { return false }
        let created = handle.ensureSlices()
        if created {
            reloadProjectFromCore()
        }
        return created
    }

    // MARK: - Transport & History

    public func togglePlay() {
        guard let handle else { return }
        handle.togglePlay()
        isPlaying = !isPlaying
        playheadMs = handle.playheadMs()
        bumpRender()
    }

    public func play() {
        guard let handle else { return }
        handle.play()
        isPlaying = true
        bumpRender()
    }

    public func pause() {
        guard let handle else { return }
        handle.pause()
        isPlaying = false
        playheadMs = handle.playheadMs()
        bumpRender()
    }

    public func seek(toPlaybackMs ms: Double) {
        guard let handle else { return }
        let clamped = min(max(ms, 0), max(durationMs, 0))
        handle.seekMs(ms: clamped)
        playheadMs = clamped
        bumpRender()
    }

    public func stepFrame(delta: Int) {
        guard handle != nil else { return }
        let fps = max(15.0, recording.meta.screen.fps)
        let frameMs = 1000.0 / fps
        pause()
        seek(toPlaybackMs: playheadMs + Double(delta) * frameMs)
    }

    public func toggleLoop() {
        guard let handle else { return }
        isLooping.toggle()
        handle.setLooping(looping: isLooping)
    }

    public func undo() {
        guard let handle, canUndo else { return }
        handle.undo()
        reloadProjectFromCore()
    }

    public func redo() {
        guard let handle, canRedo else { return }
        handle.redo()
        reloadProjectFromCore()
    }

    public func saveNow() {
        guard let handle else { return }
        handle.saveNow()
        postStatus("Saved")
    }

    // MARK: - Timeline Actions

    public func splitAtPlayhead() {
        guard let handle else { return }
        handle.splitAtPlayhead()
        reloadProjectFromCore()
        postStatus("Split clip at \(EditorTimecodeFormatter.timecode(ms: playheadMs))")
    }

    public func addZoomAtPlayhead() {
        guard let handle else { return }
        let newID = handle.addZoomAtPlayhead()
        reloadProjectFromCore()
        selection = .zoom(newID)
    }

    public func addZoom(atPlaybackMs playbackMs: Double) {
        seek(toPlaybackMs: playbackMs)
        addZoomAtPlayhead()
    }

    public func addZoom(sourceStart: Double, sourceEnd: Double) {
        let clampedStart = min(max(sourceStart, 0), sourceDurationMs)
        let clampedEnd = min(max(sourceEnd, clampedStart), sourceDurationMs)
        guard clampedEnd - clampedStart >= KairoZoom.minLengthMs else { return }

        var createdID: UInt64 = 0
        mutateProject(rebuildAudio: false) { draft in
            let id = draft.timeline.allocateId()
            createdID = id
            draft.timeline.zooms.append(
                KairoZoom(
                    id: id,
                    start: clampedStart,
                    end: clampedEnd,
                    scale: draft.style.defaultZoom
                )
            )
        }
        if createdID != 0 {
            selection = .zoom(createdID)
        }
    }

    public func addMaskAtPlayhead() {
        guard let handle else { return }
        let newID = handle.addMaskAtPlayhead()
        reloadProjectFromCore()
        selection = .mask(newID)
    }

    public func addMask(sourceStart: Double, sourceEnd: Double) {
        let clampedStart = min(max(sourceStart, 0), sourceDurationMs)
        let clampedEnd = min(max(sourceEnd, clampedStart), sourceDurationMs)
        guard clampedEnd - clampedStart >= KairoMask.minLengthMs else { return }

        var createdID: UInt64 = 0
        mutateProject(rebuildAudio: false) { draft in
            let id = draft.timeline.allocateId()
            createdID = id
            draft.timeline.masks.append(
                KairoMask(
                    id: id,
                    start: clampedStart,
                    end: clampedEnd
                )
            )
        }
        if createdID != 0 {
            selection = .mask(createdID)
        }
    }

    public func addLayoutAtPlayhead() {
        guard let handle, recording.hasCamera else { return }
        let newID = handle.addLayoutAtPlayhead()
        reloadProjectFromCore()
        selection = .layout(newID)
    }

    public func deleteSelection() {
        switch selection {
        case .none:
            return
        case .cutSeam(let sliceID):
            mutateProject { draft in
                if let idx = draft.timeline.slices.firstIndex(where: { $0.id == sliceID }) {
                    draft.timeline.slices[idx].cursorTransition = .none
                }
            }
            selection = .none
        case .voiceOver(let id):
            deleteVoiceOver(id: id)
        case .slice, .zoom, .mask, .layout:
            guard let handle else { return }
            handle.deleteSelection(selection: selection.ffiSelection)
            selection = .none
            reloadProjectFromCore()
        }
    }

    public func deleteVoiceOver(id: UInt64) {
        mutateProject { draft in
            draft.timeline.voiceovers.removeAll { $0.id == id }
        }
        if case .voiceOver(let current) = selection, current == id {
            selection = .none
        }
    }

    public static func exposureDismissKey(_ exposure: ExposureDto) -> String {
        "\(exposure.maskId):\(Int(exposure.startSourceMs.rounded())):\(Int(exposure.endSourceMs.rounded()))"
    }

    public var visibleExposures: [ExposureDto] {
        exposures.filter { !dismissedExposureKeys.contains(Self.exposureDismissKey($0)) }
    }

    public func activeExposures(forMaskID maskID: UInt64) -> [ExposureDto] {
        visibleExposures.filter { $0.maskId == maskID }
    }

    public func dismissExposure(_ exposure: ExposureDto) {
        dismissedExposureKeys.insert(Self.exposureDismissKey(exposure))
    }

    public func cutExposure(_ exposure: ExposureDto) {
        guard let handle else { return }
        let didCut = handle.cutExposure(
            maskId: exposure.maskId,
            startSourceMs: exposure.startSourceMs,
            endSourceMs: exposure.endSourceMs
        )
        if didCut {
            reloadProjectFromCore()
            postStatus("Cut exposed frames")
        }
    }

    public func pickZoomTarget(zoomID: UInt64, normX: Double, normY: Double) {
        guard let handle else { return }
        handle.pickZoomTarget(zoomId: zoomID, normX: normX, normY: normY)
        reloadProjectFromCore()
    }

    public func regenerateAutoZooms() {
        guard let handle else { return }
        let count = handle.regenerateAutoZooms()
        reloadProjectFromCore()
        postStatus(count == 1 ? "Generated 1 auto-zoom" : "Generated \(count) auto-zooms")
    }

    public func speedUpTyping(speed: Double) {
        guard let handle else { return }
        let count = handle.speedUpTyping(speed: speed)
        reloadProjectFromCore()
        if count > 0 {
            postStatus(String(format: "Sped up %d typing range%@ to %.0f×", count, count == 1 ? "" : "s", speed))
        } else {
            postStatus("No typing ranges detected")
        }
    }

    // MARK: - Captions & Voice-Over

    public func startTranscription(engine: TranscriptionEngineDto) {
        guard let handle else { return }
        handle.startTranscription(engine: engine)
        isTranscribing = true
        postStatus("Transcribing audio…")
    }

    public func editCaptionLine(index: UInt32, newText: String) {
        guard let handle else { return }
        do {
            try handle.editCaptionLine(lineIndex: index, newText: newText)
            captionLines = handle.captionLines()
            bumpRender()
        } catch {
            postStatus("Caption edit failed: \(error.localizedDescription)")
        }
    }

    public func toggleVoiceOverRecording() {
        guard let handle else { return }
        if isRecordingVoiceOver {
            handle.stopVoiceover()
            isRecordingVoiceOver = false
            reloadProjectFromCore()
            postStatus("Voice-over saved")
        } else {
            do {
                try handle.startVoiceover()
                isRecordingVoiceOver = true
                voiceOverElapsedSeconds = 0
            } catch {
                postStatus("Voice-over error: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Asset Imports

    @discardableResult
    public func importImageBackground(from url: URL) -> Bool {
        guard let handle else { return false }
        let standardized = url.standardizedFileURL
        do {
            let relative = try handle.importAsset(sourcePath: standardized.path, stem: "background")
            mutateProject { draft in
                draft.style.background = .image(path: relative)
            }
            activeCustomImageURL = standardized
            postStatus("Imported background image")
            return true
        } catch {
            postStatus("Could not import image: \(error.localizedDescription)")
            return false
        }
    }

    public func importDesktopWallpaper() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first,
              let url = NSWorkspace.shared.desktopImageURL(for: screen)
        else {
            postStatus("Could not read macOS desktop wallpaper")
            return
        }
        importImageBackground(from: url)
    }

    public func importBackgroundMusic(from url: URL) {
        guard let handle else { return }
        do {
            let relative = try handle.importAsset(sourcePath: url.path, stem: "music")
            mutateProject { draft in
                draft.style.audio.music = relative
            }
            postStatus("Added background music")
        } catch {
            postStatus("Could not import audio: \(error.localizedDescription)")
        }
    }

    // MARK: - Presets

    public func refreshPresets() {
        presets = KairoClient.presets()
    }

    public func applyPreset(named name: String) {
        guard let handle else { return }
        do {
            try handle.applyPreset(name: name)
            reloadProjectFromCore()
            postStatus("Applied preset “\(name)”")
        } catch {
            postStatus("Preset failed: \(error.localizedDescription)")
        }
    }

    public func saveCurrentAsPreset(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        do {
            try KairoClient.savePreset(name: trimmed, style: project.style, packageDir: packagePath)
            refreshPresets()
            postStatus("Saved preset “\(trimmed)”")
        } catch {
            postStatus("Could not save preset: \(error.localizedDescription)")
        }
    }

    public func setDefaultPreset(named name: String?) {
        do {
            try KairoClient.setDefaultPreset(name: name)
            refreshPresets()
            postStatus(name.map { "Default preset: \($0)" } ?? "Cleared default preset")
        } catch {
            postStatus("Could not update default preset: \(error.localizedDescription)")
        }
    }

    public func deletePreset(named name: String) {
        do {
            try KairoClient.deletePreset(name: name)
            refreshPresets()
            postStatus("Deleted preset “\(name)”")
        } catch {
            postStatus("Could not delete preset: \(error.localizedDescription)")
        }
    }

    // MARK: - Export

    public func refreshExportEstimate(for settings: KairoExportSettings? = nil) {
        guard let handle else { return }
        exportEstimate = try? handle.estimateExport(settings ?? project.export)
    }

    public func startExport(settings: KairoExportSettings? = nil, outputPath: String? = nil, copyWhenDone: Bool = false) {
        guard let handle else { return }
        let resolved = settings ?? project.export
        if resolved != project.export {
            mutateProject(coalesce: false, rebuildAudio: false) { draft in
                draft.export = resolved
            }
        }
        awaitingExportCancel = false
        ignoreExportOutcomeUntilNextStart = false
        copyOnExportFinish = copyWhenDone
        do {
            let output = try handle.startExport(settings: resolved, outputPath: outputPath)
            lastExportStartedAt = Date()
            lastExportOutputPath = output
            exportState = .exporting(progress: 0, startedAt: lastExportStartedAt, outputPath: output)
            isFreshRecording = false
        } catch {
            exportState = .failed(error.localizedDescription)
            postStatus("Export failed: \(error.localizedDescription)")
        }
    }

    public func quickExportAndCopy() {
        guard handle != nil else { return }
        startExport(settings: project.export, outputPath: nil, copyWhenDone: true)
        showExportSheet = true
    }

    public func cancelExport() {
        let wasExporting = exportState.isExporting
        handle?.cancelExport()
        copyOnExportFinish = false
        awaitingExportCancel = wasExporting
        ignoreExportOutcomeUntilNextStart = true
        exportState = .idle
        if wasExporting {
            postStatus("Export canceled")
        }
    }

    /// Returns a completed or failed export sheet back to the export settings form.
    public func dismissExportResult() {
        guard !exportState.isExporting else { return }
        handle?.cancelExport()
        copyOnExportFinish = false
        ignoreExportOutcomeUntilNextStart = true
        if exportState != .idle {
            exportState = .idle
        }
    }

    public func copyFileToClipboard(path: String) {
        let url = URL(fileURLWithPath: path)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.writeObjects([url as NSURL])
        postStatus("Copied file to clipboard")
    }

    public func revealInFinder(path: String) {
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
    }

    public func openExportedFile(path: String) {
        NSWorkspace.shared.open(URL(fileURLWithPath: path))
    }

    // MARK: - Coordinate Bridges

    public func previewToRecording(normX: Double, normY: Double) -> KairoVec2? {
        handle?.previewToRecording(normX: normX, normY: normY).map(KairoVec2.init(dto:))
    }

    public func recordingToPreview(_ rect: KairoRect) -> KairoRect? {
        handle?.recordingToPreview(rect: rect.asRectDto).map(KairoRect.init(dto:))
    }

    // MARK: - Internal Synchronization

    public func postStatus(_ message: String) {
        statusMessage = message
        statusDismissTask?.cancel()
        statusDismissTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3.5))
            guard !Task.isCancelled, let self else { return }
            if self.statusMessage == message {
                self.statusMessage = nil
            }
        }
    }

    private func reloadProjectFromCore() {
        guard let handle else { return }
        if let reloaded = try? handle.loadProject(), reloaded != project {
            project = reloaded
        }
        syncPostMutationMetadata()
        validateSelection()
    }

    private func syncPostMutationMetadata() {
        guard let handle else { return }
        timeMapLinks = handle.timeMapLinks()
        durationMs = max(1, handle.durationMs())
        playheadMs = min(handle.playheadMs(), durationMs)
        canUndo = handle.canUndo()
        canRedo = handle.canRedo()
        outputAspectRatio = Self.safeAspect(handle.outputAspect())
        exportEstimate = try? handle.estimateExport(project.export)
        bumpRender()
    }

    private func bumpRender() {
        renderRevision &+= 1
    }

    private func validateSelection() {
        switch selection {
        case .none:
            break
        case .slice(let id):
            if !project.timeline.slices.contains(where: { $0.id == id }) { selection = .none }
        case .cutSeam(let id):
            if !project.timeline.slices.contains(where: { $0.id == id }) { selection = .none }
        case .zoom(let id):
            if !project.timeline.zooms.contains(where: { $0.id == id }) { selection = .none }
        case .mask(let id):
            if !project.timeline.masks.contains(where: { $0.id == id }) { selection = .none }
        case .layout(let id):
            if !project.timeline.layouts.contains(where: { $0.id == id }) { selection = .none }
        case .voiceOver(let id):
            if !project.timeline.voiceovers.contains(where: { $0.id == id }) { selection = .none }
        }
    }

    private func startTickLoop() {
        tickTask?.cancel()
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                guard !Task.isCancelled, let self else { break }
                self.applyTick()
            }
        }
    }

    private func applyTick() {
        guard let handle else { return }
        let tick = handle.tick()

        if abs(playheadMs - tick.playheadMs) > 0.5 {
            playheadMs = tick.playheadMs
        }
        let nextDuration = max(1, tick.durationMs)
        if abs(durationMs - nextDuration) > 0.5 {
            durationMs = nextDuration
        }
        if isPlaying != tick.isPlaying {
            isPlaying = tick.isPlaying
            bumpRender()
        }
        if canUndo != tick.canUndo {
            canUndo = tick.canUndo
        }
        if canRedo != tick.canRedo {
            canRedo = tick.canRedo
        }
        if isRecordingVoiceOver != tick.isRecordingVoiceover {
            isRecordingVoiceOver = tick.isRecordingVoiceover
        }
        if abs(voiceOverElapsedSeconds - tick.voiceoverElapsedS) > 0.01 {
            voiceOverElapsedSeconds = tick.voiceoverElapsedS
        }
        if exposures != tick.exposures {
            exposures = tick.exposures
        }
        if isMaskScanning != tick.maskScanBusy {
            isMaskScanning = tick.maskScanBusy
        }

        let wasTranscribing = isTranscribing
        if isTranscribing != tick.isTranscribing {
            isTranscribing = tick.isTranscribing
        }
        if transcribePhase != tick.transcribePhase {
            transcribePhase = tick.transcribePhase
        }
        if transcribePermille != tick.transcribePermille {
            transcribePermille = tick.transcribePermille
        }
        if wasTranscribing && !isTranscribing {
            captionLines = handle.captionLines()
            whisperModels = KairoClient.whisperModels()
            bumpRender()
        }

        if !trackPeaks.ready {
            let latestPeaks = handle.trackPeaks()
            if latestPeaks.ready {
                trackPeaks = latestPeaks
            }
        }

        if tick.isExporting {
            if !awaitingExportCancel {
                let nextState: EditorExportState = .exporting(
                    progress: tick.exportProgress,
                    startedAt: lastExportStartedAt,
                    outputPath: lastExportOutputPath
                )
                if exportState != nextState {
                    exportState = nextState
                }
            }
        } else {
            if awaitingExportCancel {
                awaitingExportCancel = false
            } else if !ignoreExportOutcomeUntilNextStart, let outcome = tick.exportOutcome {
                switch outcome {
                case .succeeded(let stats):
                    let nextState: EditorExportState = .succeeded(stats)
                    if exportState != nextState {
                        exportState = nextState
                        if copyOnExportFinish {
                            copyOnExportFinish = false
                            copyFileToClipboard(path: stats.outputPath)
                        }
                    }
                case .failed(let message):
                    let nextState: EditorExportState = .failed(message)
                    if exportState != nextState {
                        exportState = nextState
                    }
                    copyOnExportFinish = false
                }
            }
        }

        if let status = tick.status {
            postStatus(status)
        }

        if tick.projectChanged {
            reloadProjectFromCore()
            captionLines = handle.captionLines()
            typingRanges = handle.typingRanges()
        }
    }

    private nonisolated static func safeAspect(_ raw: Float) -> CGFloat {
        guard raw.isFinite, raw > 0.1, raw < 10.0 else { return 16.0 / 9.0 }
        return CGFloat(raw)
    }
}
