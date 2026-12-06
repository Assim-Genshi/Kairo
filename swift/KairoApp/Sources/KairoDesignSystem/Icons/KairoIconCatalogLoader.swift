import Foundation
import KubaiIcons
import Observation

/// Manages asynchronous background decoding of KubaiIcons' compressed vector catalog
/// (`line.json.deflate`, ~5 MB / 1,438 icons) so app launch and initial window presentation
/// never block the main thread.
@Observable
@MainActor
public final class KairoIconCatalogLoader {
    public static let shared = KairoIconCatalogLoader()

    /// True while background warmup is in flight. Views defer touching `KubaiLineIcon`
    /// during this brief window so `LineCatalog` finishes decoding off the main thread.
    public private(set) var isWarmingAsync: Bool = false

    @ObservationIgnored private var isReady: Bool = false
    @ObservationIgnored private var warmupTask: Task<Void, Never>?
    @ObservationIgnored private var readyCallbacks: [@MainActor () -> Void] = []

    private init() {}

    /// Starts decoding the Kubai icon catalog on a background thread once at app startup.
    public func prepareAsync() {
        guard !isReady, warmupTask == nil else { return }
        isWarmingAsync = true
        warmupTask = Task.detached(priority: .userInitiated) {
            // Triggers KubaiIcons' `LineCatalog.icons` one-time JSON decompression & parse off-main.
            _ = KubaiLineName.fullscreen.category
            await MainActor.run {
                KairoIconCatalogLoader.shared.completeWarmup()
            }
        }
    }

    /// Runs `action` immediately if the icon catalog is already available (or wasn't deferred),
    /// or invokes it on the main actor the moment background warmup finishes.
    public func whenReady(_ action: @escaping @MainActor () -> Void) {
        if !isWarmingAsync {
            action()
        } else {
            readyCallbacks.append(action)
        }
    }

    internal func markReadySynchronously() {
        isReady = true
        isWarmingAsync = false
    }

    private func completeWarmup() {
        isReady = true
        isWarmingAsync = false
        warmupTask = nil
        let callbacks = readyCallbacks
        readyCallbacks.removeAll()
        for callback in callbacks {
            callback()
        }
    }
}
