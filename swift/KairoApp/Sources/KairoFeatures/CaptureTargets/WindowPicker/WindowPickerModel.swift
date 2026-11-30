import CoreGraphics
import Foundation
import Observation

/// Observable state backing the multi-display visual window picker with live refresh support.
@Observable
@MainActor
public final class WindowPickerModel {
    public private(set) var windows: [PickableWindow] = []
    public private(set) var isLoading = false
    public var hoveredWindowID: UInt32?

    public var onWindowsUpdated: (([PickableWindow]) -> Void)?

    private let catalog: any WindowCataloging
    private var loadTask: Task<Void, Never>?
    private var lastHoverPoint: CGPoint?
    private var lastHoverDisplayID: UInt32?

    public init(catalog: any WindowCataloging) {
        self.catalog = catalog
    }

    public func load() {
        loadTask?.cancel()
        isLoading = true
        hoveredWindowID = nil
        let catalog = self.catalog
        loadTask = Task { [weak self] in
            let loaded = await catalog.fetchPickableWindows()
            guard !Task.isCancelled, let self else { return }
            self.applyFetchedWindows(loaded)
        }
    }

    /// Continuously refreshes the window catalog while the picker overlay is open so newly
    /// created, moved, resized, or closed windows appear immediately without reopening the picker.
    public func startLiveRefresh(interval: Duration = .milliseconds(800)) {
        loadTask?.cancel()
        if windows.isEmpty {
            isLoading = true
        }
        let catalog = self.catalog
        loadTask = Task { [weak self] in
            while !Task.isCancelled {
                let loaded = await catalog.fetchPickableWindows()
                guard !Task.isCancelled, let self else { break }
                self.applyFetchedWindows(loaded)
                do {
                    try await Task.sleep(for: interval)
                } catch {
                    break
                }
            }
        }
    }

    public func cancelLoad() {
        loadTask?.cancel()
        loadTask = nil
    }

    public func windows(on displayID: UInt32) -> [PickableWindow] {
        windows.filter { $0.displayID == displayID }
    }

    public func hoveredWindow(on displayID: UInt32) -> PickableWindow? {
        guard let hoveredWindowID else { return nil }
        return windows.first { $0.id == hoveredWindowID && $0.displayID == displayID }
    }

    public func updateHover(at point: CGPoint?, onDisplay displayID: UInt32) {
        if let point {
            lastHoverPoint = point
            lastHoverDisplayID = displayID
        } else if lastHoverDisplayID == displayID {
            lastHoverPoint = nil
            lastHoverDisplayID = nil
        }

        let nextID = point.flatMap { WindowHitTester.window(at: $0, onDisplay: displayID, in: windows)?.id }
        if hoveredWindowID != nextID {
            hoveredWindowID = nextID
        }
    }

    public func selectWindow(at point: CGPoint, onDisplay displayID: UInt32) -> PickedWindow? {
        WindowHitTester.window(at: point, onDisplay: displayID, in: windows)?.pickedWindow
    }

    private func applyFetchedWindows(_ loaded: [PickableWindow]) {
        let didChange = windows != loaded
        if didChange {
            windows = loaded
        }
        if isLoading {
            isLoading = false
        }
        if let point = lastHoverPoint, let displayID = lastHoverDisplayID {
            let nextID = WindowHitTester.window(at: point, onDisplay: displayID, in: windows)?.id
            if hoveredWindowID != nextID {
                hoveredWindowID = nextID
            }
        } else if let hoveredWindowID, !windows.contains(where: { $0.id == hoveredWindowID }) {
            self.hoveredWindowID = nil
        }
        if didChange {
            onWindowsUpdated?(loaded)
        }
    }
}
