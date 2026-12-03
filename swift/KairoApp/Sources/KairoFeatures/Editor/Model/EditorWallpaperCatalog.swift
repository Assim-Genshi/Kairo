import AppKit
import Foundation
import Observation
import KairoKit

/// Cached wallpaper metadata and asynchronously rendered procedural thumbnails from Rust.
@Observable
@MainActor
public final class EditorWallpaperCatalog {
    public static let shared = EditorWallpaperCatalog()

    public private(set) var wallpapers: [WallpaperDto] = []
    public private(set) var thumbnails: [String: NSImage] = [:]

    @ObservationIgnored private var loadingIDs: Set<String> = []

    private init() {
        self.wallpapers = KairoClient.wallpapers()
    }

    public func ensureLoaded() {
        if wallpapers.isEmpty {
            wallpapers = KairoClient.wallpapers()
        }
        for wallpaper in wallpapers {
            loadThumbnailIfNeeded(id: wallpaper.id)
        }
    }

    public func loadThumbnailIfNeeded(id: String) {
        guard thumbnails[id] == nil, !loadingIDs.contains(id) else { return }
        loadingIDs.insert(id)
        Task.detached(priority: .utility) {
            let png = try? KairoClient.wallpaperThumbnailPng(id: id, width: 160, height: 100)
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.loadingIDs.remove(id)
                if let png, let image = NSImage(data: png) {
                    self.thumbnails[id] = image
                }
            }
        }
    }
}
