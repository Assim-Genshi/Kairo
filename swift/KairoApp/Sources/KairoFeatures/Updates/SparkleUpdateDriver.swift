import AppKit
import Foundation
import OSLog
import Sparkle

/// Sparkle 2-backed `KairoUpdateDriver` that safely skips initialization until the bundle
/// provides a valid `.app` wrapper, `SUFeedURL`, and `SUPublicEDKey`.
@MainActor
public final class SparkleUpdateDriver: KairoUpdateDriver {
    public static func hasRequiredConfiguration(in bundle: Bundle = .main) -> Bool {
        guard bundle.bundleURL.pathExtension == "app" else {
            return false
        }
        guard let rawFeedURL = (bundle.object(forInfoDictionaryKey: "SUFeedURL") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !rawFeedURL.isEmpty,
              let feedURL = URL(string: rawFeedURL),
              feedURL.scheme?.lowercased() == "https",
              feedURL.host != nil
        else {
            return false
        }
        guard let publicKey = (bundle.object(forInfoDictionaryKey: "SUPublicEDKey") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !publicKey.isEmpty
        else {
            return false
        }
        return true
    }

    private let bundle: Bundle
    private var controller: SPUStandardUpdaterController?
    private var observations: [NSKeyValueObservation] = []
    private var isStarted = false

    public var onStateChange: (() -> Void)?

    public var isConfigured: Bool {
        Self.hasRequiredConfiguration(in: bundle)
    }

    public var canCheckForUpdates: Bool {
        isStarted ? (controller?.updater.canCheckForUpdates ?? false) : false
    }

    public var automaticallyChecksForUpdates: Bool {
        get { controller?.updater.automaticallyChecksForUpdates ?? false }
        set {
            guard let controller else { return }
            controller.updater.automaticallyChecksForUpdates = newValue
        }
    }

    public var automaticallyDownloadsUpdates: Bool {
        get { controller?.updater.automaticallyDownloadsUpdates ?? false }
        set {
            guard let controller else { return }
            controller.updater.automaticallyDownloadsUpdates = newValue
        }
    }

    public var lastUpdateCheckDate: Date? {
        controller?.updater.lastUpdateCheckDate
    }

    public init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    deinit {
        observations.forEach { $0.invalidate() }
    }

    public func startIfConfigured() {
        guard isConfigured, !isStarted, controller == nil else {
            return
        }

        let controller = SPUStandardUpdaterController(
            startingUpdater: false,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
        let updater = controller.updater

        let notifyStateChange: @Sendable (SPUUpdater, Any) -> Void = { [weak self] _, _ in
            Task { @MainActor [weak self] in
                self?.onStateChange?()
            }
        }

        observations = [
            updater.observe(\.canCheckForUpdates, options: [.initial, .new], changeHandler: notifyStateChange),
            updater.observe(\.automaticallyChecksForUpdates, options: [.initial, .new], changeHandler: notifyStateChange),
            updater.observe(\.automaticallyDownloadsUpdates, options: [.initial, .new], changeHandler: notifyStateChange),
            updater.observe(\.lastUpdateCheckDate, options: [.initial, .new], changeHandler: notifyStateChange),
        ]

        do {
            try updater.start()
            self.controller = controller
            self.isStarted = true
        } catch {
            let subsystem = bundle.bundleIdentifier ?? "com.kairo.app"
            Logger(subsystem: subsystem, category: "Updates")
                .error("Failed to start Sparkle updater: \(error.localizedDescription, privacy: .public)")
            observations.forEach { $0.invalidate() }
            observations.removeAll()
        }

        onStateChange?()
    }

    public func checkForUpdates() {
        guard isStarted, let controller, controller.updater.canCheckForUpdates else {
            return
        }
        NSApp.activate(ignoringOtherApps: true)
        controller.checkForUpdates(nil)
    }
}
