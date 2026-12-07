import AppKit
import Foundation
import ImageIO
import Observation

/// Persists up to the 3 most recently uploaded background image file URLs in `UserDefaults`
/// and asynchronously caches downscaled thumbnails for display in the Canvas wallpaper grid.
@Observable
@MainActor
public final class EditorRecentBackgroundStore {
    public static let shared = EditorRecentBackgroundStore()
    public static let storageKey = "kairo.editor.recentBackgroundImageURLs"
    public static let maxCount = 3

    public private(set) var urls: [URL] = []
    public private(set) var thumbnails: [URL: NSImage] = [:]
    public private(set) var desktopWallpaperURL: URL?
    public private(set) var desktopWallpaperThumbnail: NSImage?

    @ObservationIgnored private let userDefaults: UserDefaults
    @ObservationIgnored private var loadingURLs: Set<URL> = []
    @ObservationIgnored private var loadedDesktopURL: URL?
    @ObservationIgnored private var isLoadingDesktop = false

    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults

        let storedStrings = userDefaults.stringArray(forKey: Self.storageKey) ?? []
        var loaded: [URL] = []
        var seenPaths: Set<String> = []
        for raw in storedStrings {
            guard let parsed = URL(string: raw) else { continue }
            let standardized = parsed.standardizedFileURL
            guard standardized.isFileURL,
                  FileManager.default.fileExists(atPath: standardized.path),
                  seenPaths.insert(standardized.path).inserted
            else {
                continue
            }
            loaded.append(standardized)
            if loaded.count == Self.maxCount {
                break
            }
        }
        self.urls = loaded

        if loaded.map(\.absoluteString) != storedStrings {
            persist()
        }
    }

    public func recordUploadedImage(_ url: URL) {
        let standardized = url.standardizedFileURL
        guard standardized.isFileURL else { return }

        var updated = urls.filter { $0.path != standardized.path }
        updated.insert(standardized, at: 0)
        if updated.count > Self.maxCount {
            let dropped = updated.dropFirst(Self.maxCount)
            for removedURL in dropped {
                thumbnails.removeValue(forKey: removedURL)
            }
            updated = Array(updated.prefix(Self.maxCount))
        }

        urls = updated
        persist()
        loadThumbnailIfNeeded(for: standardized)
    }

    public func removeImage(_ url: URL) {
        let standardized = url.standardizedFileURL
        urls.removeAll { $0.path == standardized.path }
        thumbnails.removeValue(forKey: standardized)
        loadingURLs.remove(standardized)
        persist()
    }

    public func loadThumbnailIfNeeded(for url: URL) {
        let standardized = url.standardizedFileURL
        guard thumbnails[standardized] == nil, !loadingURLs.contains(standardized) else { return }
        loadingURLs.insert(standardized)

        Task.detached(priority: .utility) {
            let cgImage = Self.makeThumbnailCGImage(for: standardized)
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.loadingURLs.remove(standardized)
                if let cgImage {
                    self.thumbnails[standardized] = NSImage(
                        cgImage: cgImage,
                        size: NSSize(width: cgImage.width, height: cgImage.height)
                    )
                }
            }
        }
    }

    public func loadDesktopWallpaperIfNeeded() {
        let screen = NSScreen.main ?? NSScreen.screens.first
        let currentURL = screen.flatMap { NSWorkspace.shared.desktopImageURL(for: $0) }?.standardizedFileURL
        desktopWallpaperURL = currentURL
        guard let currentURL else {
            loadedDesktopURL = nil
            desktopWallpaperThumbnail = nil
            return
        }
        guard loadedDesktopURL != currentURL || desktopWallpaperThumbnail == nil, !isLoadingDesktop else {
            return
        }
        isLoadingDesktop = true

        Task.detached(priority: .utility) {
            let cgImage = Self.makeThumbnailCGImage(for: currentURL)
            await MainActor.run { [weak self] in
                guard let self else { return }
                self.isLoadingDesktop = false
                self.loadedDesktopURL = currentURL
                if let cgImage {
                    self.desktopWallpaperThumbnail = NSImage(
                        cgImage: cgImage,
                        size: NSSize(width: cgImage.width, height: cgImage.height)
                    )
                } else {
                    self.desktopWallpaperThumbnail = nil
                }
            }
        }
    }

    private func persist() {
        userDefaults.set(urls.map(\.absoluteString), forKey: Self.storageKey)
    }

    private nonisolated static func makeThumbnailCGImage(for url: URL) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return nil
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 320,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    }
}
