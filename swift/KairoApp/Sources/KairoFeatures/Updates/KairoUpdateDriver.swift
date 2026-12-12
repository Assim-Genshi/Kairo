import Foundation

/// Abstraction over the underlying macOS software updater (Sparkle in production, mock in tests/previews).
@MainActor
public protocol KairoUpdateDriver: AnyObject {
    var isConfigured: Bool { get }
    var canCheckForUpdates: Bool { get }
    var automaticallyChecksForUpdates: Bool { get set }
    var automaticallyDownloadsUpdates: Bool { get set }
    var lastUpdateCheckDate: Date? { get }
    var onStateChange: (() -> Void)? { get set }

    func startIfConfigured()
    func checkForUpdates()
}
