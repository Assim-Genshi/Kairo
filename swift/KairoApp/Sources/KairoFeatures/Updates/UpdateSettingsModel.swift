import Foundation
import Observation

/// Observable software-update state and preferences backing the App menu and Settings → General tab.
@Observable
@MainActor
public final class UpdateSettingsModel {
    public private(set) var isConfigured: Bool
    public private(set) var canCheckForUpdates: Bool
    public private(set) var lastUpdateCheckDate: Date?

    public var automaticallyChecksForUpdates: Bool {
        didSet {
            guard !isSyncingFromDriver, automaticallyChecksForUpdates != oldValue else { return }
            driver.automaticallyChecksForUpdates = automaticallyChecksForUpdates
        }
    }

    public var automaticallyDownloadsUpdates: Bool {
        didSet {
            guard !isSyncingFromDriver, automaticallyDownloadsUpdates != oldValue else { return }
            driver.automaticallyDownloadsUpdates = automaticallyDownloadsUpdates
        }
    }

    @ObservationIgnored
    private let driver: any KairoUpdateDriver

    @ObservationIgnored
    private var isSyncingFromDriver = false

    public init(driver: (any KairoUpdateDriver)? = nil) {
        let resolvedDriver = driver ?? SparkleUpdateDriver()
        self.driver = resolvedDriver
        self.isConfigured = resolvedDriver.isConfigured
        self.canCheckForUpdates = resolvedDriver.canCheckForUpdates
        self.lastUpdateCheckDate = resolvedDriver.lastUpdateCheckDate
        self.automaticallyChecksForUpdates = resolvedDriver.automaticallyChecksForUpdates
        self.automaticallyDownloadsUpdates = resolvedDriver.automaticallyDownloadsUpdates

        resolvedDriver.onStateChange = { [weak self] in
            self?.syncFromDriver()
        }
    }

    public func startIfConfigured() {
        driver.startIfConfigured()
        syncFromDriver()
    }

    public func checkForUpdates() {
        driver.checkForUpdates()
    }

    private func syncFromDriver() {
        isSyncingFromDriver = true
        defer { isSyncingFromDriver = false }

        let nextIsConfigured = driver.isConfigured
        if isConfigured != nextIsConfigured {
            isConfigured = nextIsConfigured
        }

        let nextCanCheck = driver.canCheckForUpdates
        if canCheckForUpdates != nextCanCheck {
            canCheckForUpdates = nextCanCheck
        }

        let nextLastCheckDate = driver.lastUpdateCheckDate
        if lastUpdateCheckDate != nextLastCheckDate {
            lastUpdateCheckDate = nextLastCheckDate
        }

        let nextAutoCheck = driver.automaticallyChecksForUpdates
        if automaticallyChecksForUpdates != nextAutoCheck {
            automaticallyChecksForUpdates = nextAutoCheck
        }

        let nextAutoDownload = driver.automaticallyDownloadsUpdates
        if automaticallyDownloadsUpdates != nextAutoDownload {
            automaticallyDownloadsUpdates = nextAutoDownload
        }
    }
}
