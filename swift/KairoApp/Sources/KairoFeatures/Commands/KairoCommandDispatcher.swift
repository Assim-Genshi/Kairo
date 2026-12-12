import Foundation

/// App-level target callbacks wired by `KairoAppDelegate` (or tests) for global/window commands.
public struct KairoAppCommandTarget: Sendable {
    public let toggleToolbar: @MainActor @Sendable () -> Void
    public let openLibrary: @MainActor @Sendable () -> Void
    public let openRecording: @MainActor @Sendable () -> Void
    public let openSettings: @MainActor @Sendable () -> Void
    public let openAbout: @MainActor @Sendable () -> Void
    public let checkForUpdates: @MainActor @Sendable () -> Void
    public let quit: @MainActor @Sendable () -> Void

    public init(
        toggleToolbar: @escaping @MainActor @Sendable () -> Void = {},
        openLibrary: @escaping @MainActor @Sendable () -> Void = {},
        openRecording: @escaping @MainActor @Sendable () -> Void = {},
        openSettings: @escaping @MainActor @Sendable () -> Void = {},
        openAbout: @escaping @MainActor @Sendable () -> Void = {},
        checkForUpdates: @escaping @MainActor @Sendable () -> Void = {},
        quit: @escaping @MainActor @Sendable () -> Void = {}
    ) {
        self.toggleToolbar = toggleToolbar
        self.openLibrary = openLibrary
        self.openRecording = openRecording
        self.openSettings = openSettings
        self.openAbout = openAbout
        self.checkForUpdates = checkForUpdates
        self.quit = quit
    }
}

/// Central `@MainActor` router executing `KairoCommandAction` intents against app/window/editor targets.
@MainActor
public final class KairoCommandDispatcher {
    public static let shared = KairoCommandDispatcher()

    private var appTarget: KairoAppCommandTarget?

    public init() {}

    public func registerAppTarget(_ target: KairoAppCommandTarget) {
        self.appTarget = target
    }

    @discardableResult
    public func dispatch(
        _ id: KairoCommandID,
        editorModel: EditorModel? = nil,
        onNewRecording: (() -> Void)? = nil
    ) -> Bool {
        let command = KairoCommandCatalog.command(for: id)
        return dispatch(command.action, editorModel: editorModel, onNewRecording: onNewRecording)
    }

    @discardableResult
    public func dispatch(
        _ action: KairoCommandAction,
        editorModel: EditorModel? = nil,
        onNewRecording: (() -> Void)? = nil
    ) -> Bool {
        switch action {
        case .app(let appAction):
            guard let appTarget else { return false }
            switch appAction {
            case .toggleToolbar: appTarget.toggleToolbar()
            case .checkForUpdates: appTarget.checkForUpdates()
            case .quit: appTarget.quit()
            }
            return true

        case .window(let windowAction):
            guard let appTarget else { return false }
            switch windowAction {
            case .openLibrary: appTarget.openLibrary()
            case .openRecording: appTarget.openRecording()
            case .openSettings: appTarget.openSettings()
            case .openAbout: appTarget.openAbout()
            }
            return true

        case .library(let libraryAction):
            switch libraryAction {
            case .newRecording:
                if let onNewRecording {
                    onNewRecording()
                    return true
                }
                return false
            }

        case .editor(let editorAction):
            guard let editorModel else { return false }
            switch editorAction {
            case .toggleCommandBar:
                editorModel.toggleCommandBar()
            case .undo:
                editorModel.undo()
            case .redo:
                editorModel.redo()
            case .save:
                editorModel.saveNow()
            case .export:
                editorModel.refreshExportEstimate()
                editorModel.showExportSheet = true
            case .clearSelectionOrCrop:
                if editorModel.isCropMode {
                    editorModel.isCropMode = false
                } else {
                    editorModel.selection = .none
                }
            }
            return true

        case .timeline(let timelineAction):
            guard let editorModel else { return false }
            switch timelineAction {
            case .splitAtPlayhead:
                editorModel.splitAtPlayhead()
            case .addZoom:
                editorModel.addZoomAtPlayhead()
            case .addMask:
                editorModel.addMaskAtPlayhead()
            case .addLayout:
                editorModel.addLayoutAtPlayhead()
            case .deleteSelection:
                editorModel.deleteSelection()
            case .zoomOut:
                editorModel.timelineZoom = max(1.0, editorModel.timelineZoom / 1.35)
            case .zoomIn:
                editorModel.timelineZoom = min(8.0, editorModel.timelineZoom * 1.35)
            }
            return true

        case .playback(let playbackAction):
            guard let editorModel else { return false }
            switch playbackAction {
            case .previousFrame:
                editorModel.stepFrame(delta: -1)
            case .togglePlay:
                editorModel.togglePlay()
            case .nextFrame:
                editorModel.stepFrame(delta: 1)
            case .toggleLoop:
                editorModel.toggleLoop()
            }
            return true

        case .inspector(let tab):
            guard let editorModel else { return false }
            editorModel.selection = .none
            editorModel.activeTab = tab
            return true
        }
    }
}
