import AppKit
import Foundation
import UniformTypeIdentifiers
import KairoKit

/// Coordinates Kairo's standalone Editor windows, Project Library window, `NSOpenPanel`,
/// Finder `.kairo` document opens, and post-recording auto-open handoff.
@MainActor
public final class EditorWindowManager {
    private let themeModel: ThemeSettingsModel
    private let onShowRecordingToolbar: () -> Void

    private var openEditors: [String: EditorWindowController] = [:]
    private var libraryController: ProjectLibraryWindowController?

    public init(
        themeModel: ThemeSettingsModel,
        onShowRecordingToolbar: @escaping () -> Void
    ) {
        self.themeModel = themeModel
        self.onShowRecordingToolbar = onShowRecordingToolbar
    }

    public var hasOpenEditorWindows: Bool {
        !openEditors.isEmpty
    }

    public func showLibrary() {
        let controller = ensureLibraryController()
        controller.show()
    }

    public func openProject(at path: String, isFreshRecording: Bool = false) {
        let canonical = URL(fileURLWithPath: path).standardizedFileURL.path
        if let existing = openEditors[canonical] {
            existing.show()
            return
        }

        do {
            let controller = try EditorWindowController(
                packagePath: canonical,
                isFreshRecording: isFreshRecording,
                themeModel: themeModel,
                onSelectProject: { [weak self] editorController, targetPath in
                    self?.switchProject(in: editorController, to: targetPath)
                },
                onOpenLibrary: { [weak self] in
                    self?.showLibrary()
                },
                onClosed: { [weak self] closedPath in
                    self?.openEditors.removeValue(forKey: closedPath)
                    self?.libraryController?.refreshIfVisible()
                }
            )
            openEditors[canonical] = controller
            controller.show()
            libraryController?.refreshIfVisible()
        } catch {
            presentOpenError(error, for: canonical)
        }
    }

    public func switchProject(in controller: EditorWindowController, to path: String) {
        let canonical = URL(fileURLWithPath: path).standardizedFileURL.path
        if controller.packagePath == canonical {
            return
        }
        if let existing = openEditors[canonical], existing !== controller {
            existing.show()
            return
        }

        do {
            let previousPath = try controller.replaceProject(at: canonical, isFreshRecording: false)
            openEditors.removeValue(forKey: previousPath)
            openEditors[canonical] = controller
            controller.show()
            libraryController?.refreshIfVisible()
        } catch {
            presentOpenError(error, for: canonical)
        }
    }

    public func openRecordingPanel() {
        let panel = NSOpenPanel()
        panel.title = "Open Kairo Recording"
        panel.prompt = "Open"
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.treatsFilePackagesAsDirectories = false
        panel.directoryURL = URL(fileURLWithPath: KairoClient.defaultProjectsDirectory, isDirectory: true)

        var types: [UTType] = []
        if let kairoType = UTType(filenameExtension: "kairo") {
            types.append(kairoType)
        }
        if let glideType = UTType(filenameExtension: "glide") {
            types.append(glideType)
        }
        if !types.isEmpty {
            panel.allowedContentTypes = types
        }

        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        openProject(at: url.path, isFreshRecording: false)
    }

    public func handleOpenURLs(_ urls: [URL]) {
        for url in urls {
            let ext = url.pathExtension.lowercased()
            if ext == "kairo" || ext == "glide" {
                openProject(at: url.path, isFreshRecording: false)
            }
        }
    }

    public func recentProjects(limit: Int = 8) -> [ProjectSummaryDto] {
        Array(KairoClient.projects().prefix(limit))
    }

    private func ensureLibraryController() -> ProjectLibraryWindowController {
        if let libraryController {
            return libraryController
        }
        let controller = ProjectLibraryWindowController(
            themeModel: themeModel,
            onOpenProject: { [weak self] path in
                self?.openProject(at: path, isFreshRecording: false)
            },
            onOpenFromDisk: { [weak self] in
                self?.openRecordingPanel()
            },
            onStartNewRecording: { [weak self] in
                self?.onShowRecordingToolbar()
            }
        )
        libraryController = controller
        return controller
    }

    private func presentOpenError(_ error: Error, for path: String) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Could not open recording"
        alert.informativeText = "\(URL(fileURLWithPath: path).lastPathComponent)\n\n\(error.localizedDescription)"
        alert.runModal()
    }
}
