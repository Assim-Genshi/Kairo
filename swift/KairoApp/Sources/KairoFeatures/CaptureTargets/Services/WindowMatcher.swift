import Foundation

/// Pure matching and deduplication helpers for reconciling saved and live windows.
public enum WindowMatcher {
    /// Reconciles a previously saved `PickedWindow` against a fresh live window list:
    /// 1. Exact window ID match (keeps tracking even when title or monitor changes).
    /// 2. Exact app + non-empty title match (re-links after app relaunch).
    /// 3. Frontmost window belonging to the same app.
    public static func reconcile(
        saved: PickedWindow,
        against liveWindows: [PickableWindow]
    ) -> PickedWindow? {
        let ordered = deduplicatedForMenu(liveWindows)

        if let exactID = ordered.first(where: { $0.id == saved.id }) {
            return exactID.pickedWindow
        }

        if !saved.title.isEmpty,
           let exactTitle = ordered.first(where: { $0.app == saved.app && $0.title == saved.title }) {
            return exactTitle.pickedWindow
        }

        if let sameApp = ordered.first(where: { $0.app == saved.app }) {
            return sameApp.pickedWindow
        }

        return nil
    }

    /// Deduplicates multi-display window projections by `id` (keeping the instance with the
    /// largest area) and orders front-to-back by `zOrder`.
    public static func deduplicatedForMenu(_ windows: [PickableWindow]) -> [PickableWindow] {
        var bestByID: [UInt32: PickableWindow] = [:]
        for window in windows {
            if let existing = bestByID[window.id] {
                let existingArea = existing.rect.width * existing.rect.height
                let candidateArea = window.rect.width * window.rect.height
                if candidateArea > existingArea {
                    bestByID[window.id] = window
                }
            } else {
                bestByID[window.id] = window
            }
        }

        return bestByID.values.sorted { lhs, rhs in
            if lhs.zOrder != rhs.zOrder {
                return lhs.zOrder < rhs.zOrder
            }
            if lhs.app != rhs.app {
                return lhs.app.localizedCaseInsensitiveCompare(rhs.app) == .orderedAscending
            }
            if lhs.title != rhs.title {
                return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
            }
            return lhs.id < rhs.id
        }
    }
}
