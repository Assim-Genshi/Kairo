import AppKit
import Foundation
import Observation
import KairoKit

/// Observable data source for Kairo's standalone Project Library window.
/// Scans `~/Movies/Kairo` for `.kairo` (and legacy `.glide`) packages and loads thumbnails asynchronously.
@Observable
@MainActor
public final class ProjectLibraryModel {
    public private(set) var projects: [ProjectSummaryDto] = []
    public private(set) var thumbnails: [String: NSImage] = [:]
    public var searchQuery: String = ""
    public var sortOrder: ProjectLibrarySortOrder = .newest
    public var isLoading: Bool = false
    public var errorMessage: String?

    @ObservationIgnored private var loadingPaths: Set<String> = []
    @ObservationIgnored private var thumbnailModifiedMs: [String: UInt64] = [:]
    @ObservationIgnored private let projectsDirectory: String

    public init(projectsDirectory: String = KairoClient.defaultProjectsDirectory) {
        self.projectsDirectory = projectsDirectory
    }

    public var filteredProjects: [ProjectSummaryDto] {
        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        let matching = trimmed.isEmpty
            ? projects
            : projects.filter { $0.name.localizedCaseInsensitiveContains(trimmed) }

        switch sortOrder {
        case .newest:
            return matching.sorted { $0.modifiedEpochMs > $1.modifiedEpochMs }
        case .oldest:
            return matching.sorted { $0.modifiedEpochMs < $1.modifiedEpochMs }
        case .name:
            return matching.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        case .longest:
            return matching.sorted { $0.durationMs > $1.durationMs }
        }
    }

    public func refresh() {
        isLoading = true
        errorMessage = nil
        let directory = projectsDirectory
        Task.detached(priority: .userInitiated) {
            let scanned = KairoClient.projects(in: directory)
            await MainActor.run { [weak self] in
                guard let self else { return }
                let stalePaths = scanned.compactMap { item -> String? in
                    guard let cachedMs = self.thumbnailModifiedMs[item.path],
                          cachedMs != item.modifiedEpochMs
                    else {
                        return nil
                    }
                    return item.path
                }
                self.projects = scanned
                self.isLoading = false
                for path in stalePaths {
                    self.thumbnails.removeValue(forKey: path)
                    self.thumbnailModifiedMs.removeValue(forKey: path)
                    self.loadThumbnailIfNeeded(for: path)
                }
            }
        }
    }

    public func loadThumbnailIfNeeded(for path: String) {
        guard thumbnails[path] == nil, !loadingPaths.contains(path) else { return }
        loadingPaths.insert(path)
        let modifiedMs = projects.first(where: { $0.path == path })?.modifiedEpochMs
        let previewURL = KairoClient.projectPreviewURL(for: path)
        Task.detached(priority: .utility) {
            let bytes: Data?
            if let stored = try? Data(contentsOf: previewURL), !stored.isEmpty {
                bytes = stored
            } else {
                bytes = try? KairoClient.projectThumbnailPng(path: path, maxWidth: 640)
            }
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.loadingPaths.remove(path)
                if let bytes, let image = NSImage(data: bytes) {
                    self.thumbnails[path] = image
                    if let modifiedMs {
                        self.thumbnailModifiedMs[path] = modifiedMs
                    }
                }
            }
        }
    }

    public func renameProject(at path: String, to newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        do {
            let renamedPath = try KairoClient.renameProject(at: path, to: trimmed)
            if let existingThumb = thumbnails.removeValue(forKey: path) {
                thumbnails[renamedPath] = existingThumb
            }
            if let modifiedMs = thumbnailModifiedMs.removeValue(forKey: path) {
                thumbnailModifiedMs[renamedPath] = modifiedMs
            }
            refresh()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func deleteProject(at path: String) {
        do {
            try KairoClient.deleteProject(at: path)
            thumbnails.removeValue(forKey: path)
            thumbnailModifiedMs.removeValue(forKey: path)
            projects.removeAll { $0.path == path }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    public func revealInFinder(path: String) {
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
    }
}
