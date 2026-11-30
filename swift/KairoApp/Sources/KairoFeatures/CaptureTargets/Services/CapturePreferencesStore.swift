import Foundation

/// Persists `CapturePreferences` as JSON in `UserDefaults`.
@MainActor
public final class CapturePreferencesStore: CapturePreferencesStoring {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "kairo.capture.preferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> CapturePreferences {
        guard let data = userDefaults.data(forKey: storageKey),
              let decoded = try? decoder.decode(CapturePreferences.self, from: data)
        else {
            return CapturePreferences()
        }
        return decoded
    }

    public func save(_ preferences: CapturePreferences) {
        guard let data = try? encoder.encode(preferences) else { return }
        userDefaults.set(data, forKey: storageKey)
    }
}
