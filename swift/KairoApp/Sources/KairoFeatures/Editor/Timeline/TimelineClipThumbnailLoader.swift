import AVFoundation
import CoreGraphics
import Foundation
import KairoDesignSystem

/// Background actor that extracts low-resolution single-frame thumbnails from a recording's
/// screen video for timeline clip previews without blocking the main thread or preview playback.
public actor TimelineClipThumbnailLoader {
    private let videoURL: URL
    private let screenOffsetMs: Double
    private let maxDimension: CGFloat
    private let maxCacheEntries: Int

    private var generator: AVAssetImageGenerator?
    private var cache: [Int: CGImage] = [:]
    private var cacheOrder: [Int] = []
    private var inFlight: [Int: Task<CGImage?, Never>] = [:]

    public init(
        packagePath: String,
        screenFile: String,
        screenOffsetMs: Double = 0,
        maxDimension: CGFloat = LayoutTokens.Editor.timelineClipThumbnailMaxDimension,
        maxCacheEntries: Int = 64
    ) {
        let resolvedFile = screenFile.isEmpty ? "screen.mov" : screenFile
        self.videoURL = URL(fileURLWithPath: packagePath, isDirectory: true)
            .appendingPathComponent("recording", isDirectory: true)
            .appendingPathComponent(resolvedFile)
        self.screenOffsetMs = screenOffsetMs
        self.maxDimension = max(32, maxDimension)
        self.maxCacheEntries = max(8, maxCacheEntries)
    }

    /// Quantizes a source timestamp into 100ms buckets so nearby frames share a cached thumbnail.
    public static func cacheKey(forSourceMs sourceMs: Double) -> Int {
        let clamped = max(0, sourceMs.isFinite ? sourceMs : 0)
        return Int((clamped / 100.0).rounded())
    }

    /// Returns a cached or asynchronously decoded low-resolution frame near `sourceMs`.
    public func thumbnail(forSourceMs sourceMs: Double) async -> CGImage? {
        guard !Task.isCancelled else { return nil }

        let key = Self.cacheKey(forSourceMs: sourceMs)
        if let cached = cache[key] {
            return cached
        }

        if let existing = inFlight[key] {
            return await existing.value
        }

        guard let generator = ensureGenerator() else { return nil }

        let targetSeconds = max(0, (sourceMs - screenOffsetMs) / 1000.0)
        let targetTime = CMTime(seconds: targetSeconds, preferredTimescale: 600)

        let task = Task<CGImage?, Never>(priority: .utility) {
            guard !Task.isCancelled else { return nil }
            do {
                let (image, _) = try await generator.image(at: targetTime)
                return image
            } catch {
                return nil
            }
        }

        inFlight[key] = task
        let image = await task.value
        inFlight[key] = nil

        if let image {
            store(image, forKey: key)
        }
        return image
    }

    /// Cancels any pending thumbnail decodes when the editor window closes.
    public func cancelAll() {
        for task in inFlight.values {
            task.cancel()
        }
        inFlight.removeAll()
        generator?.cancelAllCGImageGeneration()
    }

    private func ensureGenerator() -> AVAssetImageGenerator? {
        if let generator {
            return generator
        }
        guard FileManager.default.fileExists(atPath: videoURL.path) else {
            return nil
        }

        let asset = AVURLAsset(url: videoURL)
        let imageGenerator = AVAssetImageGenerator(asset: asset)
        imageGenerator.appliesPreferredTrackTransform = true
        imageGenerator.maximumSize = CGSize(width: maxDimension, height: maxDimension)
        let tolerance = CMTime(seconds: 0.25, preferredTimescale: 600)
        imageGenerator.requestedTimeToleranceBefore = tolerance
        imageGenerator.requestedTimeToleranceAfter = tolerance
        self.generator = imageGenerator
        return imageGenerator
    }

    private func store(_ image: CGImage, forKey key: Int) {
        if cache[key] == nil {
            cacheOrder.append(key)
        }
        cache[key] = image

        while cacheOrder.count > maxCacheEntries {
            let evicted = cacheOrder.removeFirst()
            cache.removeValue(forKey: evicted)
        }
    }
}
