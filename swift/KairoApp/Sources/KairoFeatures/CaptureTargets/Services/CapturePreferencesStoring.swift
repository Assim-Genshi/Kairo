import Foundation

/// Persistence boundary for saving and loading `CapturePreferences`.
@MainActor
public protocol CapturePreferencesStoring {
    func load() -> CapturePreferences
    func save(_ preferences: CapturePreferences)
}
