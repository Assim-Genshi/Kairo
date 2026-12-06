import AppKit
import Foundation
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

        let controller = EditorWindowController(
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
            },
            onLoadFailed: { [weak self] failedPath, error in
                self?.presentOpenError(error, for: failedPath)
            }
        )
        openEditors[canonical] = controller
        controller.show()
        libraryController?.refreshIfVisible()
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

        let previousPath = controller.replaceProject(at: canonical, isFreshRecording: false)
        openEditors.removeValue(forKey: previousPath)
        openEditors[canonical] = controller
        controller.show()
        libraryController?.refreshIfVisible()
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

        // Filter via delegate instead of `allowedContentTypes` because `.kairo` and `.glide`
        // packages are directories whose LaunchServices UTI varies across installs/machines.
        let panelDelegate = RecordingOpenPanelDelegate()
        panel.delegate = panelDelegate

        NSApp.activate(ignoringOtherApps: true)
        let response = withExtendedLifetime(panelDelegate) {
            panel.runModal()
        }
        guard response == .OK, let url = panel.url else { return }
        openProject(at: url.path, isFreshRecording: false)
    }

    public func handleOpenURLs(_ urls: [URL]) {
        for url in urls where Self.isRecordingPackageURL(url) {
            openProject(at: url.path, isFreshRecording: false)
        }
    }

    internal static func isRecordingPackageURL(_ url: URL) -> Bool {
        let resolved = url.resolvingSymlinksInPath()
        let ext = resolved.pathExtension.lowercased()
        if ext == "kairo" || ext == "glide" {
            return true
        }
        let metaURL = resolved
            .appendingPathComponent("recording", isDirectory: true)
            .appendingPathComponent("meta.json")
        return FileManager.default.fileExists(atPath: metaURL.path)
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

@MainActor
private final class RecordingOpenPanelDelegate: NSObject, NSOpenSavePanelDelegate {
    func panel(_ sender: Any, shouldEnable url: URL) -> Bool {
        if EditorWindowManager.isRecordingPackageURL(url) {
            return true
        }
        let resolved = url.resolvingSymlinksInPath()
        let values = try? resolved.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
        return values?.isDirectory == true && values?.isPackage != true
    }

    func panel(_ sender: Any, validate url: URL) throws {
        guard EditorWindowManager.isRecordingPackageURL(url) else {
            throw NSError(
                domain: "com.kairo.app",
                code: 1,
                userInfo: [
                    NSLocalizedDescriptionKey: "Select a .kairo or .glide recording package to open.",
                ]
            )
        }
    }
}
