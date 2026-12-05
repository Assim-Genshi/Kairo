import AppKit
import Foundation
import KairoDesignSystem
import Observation

/// Persistent, observable theme selection backing the settings theme switcher.
@Observable
@MainActor
public final class ThemeSettingsModel {
    public static let storageKey = "kairo.settings.appTheme"
    public static let translucentStorageKey = "kairo.settings.isTranslucent"
    public static let iconVariantStorageKey = "kairo.settings.iconVariant"
    public static let canvasDotsStorageKey = "kairo.settings.showsCanvasDots"

    public var selectedTheme: AppTheme {
        didSet {
            guard selectedTheme != oldValue else { return }
            userDefaults.set(selectedTheme.rawValue, forKey: Self.storageKey)
            applyTheme()
        }
    }

    public var isTranslucent: Bool {
        didSet {
            guard isTranslucent != oldValue else { return }
            userDefaults.set(isTranslucent, forKey: Self.translucentStorageKey)
        }
    }

    public var iconVariant: KubaiLineVariant {
        didSet {
            guard iconVariant != oldValue else { return }
            userDefaults.set(iconVariant.rawValue, forKey: Self.iconVariantStorageKey)
        }
    }

    public var showsCanvasDots: Bool {
        didSet {
            guard showsCanvasDots != oldValue else { return }
            userDefaults.set(showsCanvasDots, forKey: Self.canvasDotsStorageKey)
        }
    }

    @ObservationIgnored
    private let userDefaults: UserDefaults

    @ObservationIgnored
    private let applyAppearance: (AppTheme) -> Void

    public init(
        userDefaults: UserDefaults = .standard,
        defaultTheme: AppTheme = .system,
        defaultTranslucent: Bool = false,
        defaultIconVariant: KubaiLineVariant = .fill,
        defaultShowsCanvasDots: Bool = true,
        applyAppearance: ((AppTheme) -> Void)? = nil
    ) {
        self.userDefaults = userDefaults
        self.applyAppearance = applyAppearance ?? { theme in
            NSApp?.appearance = theme.nsAppearance
        }

        if let storedRawValue = userDefaults.string(forKey: Self.storageKey),
           let storedTheme = AppTheme(rawValue: storedRawValue)
        {
            self.selectedTheme = storedTheme
        } else {
            self.selectedTheme = defaultTheme
        }

        if userDefaults.object(forKey: Self.translucentStorageKey) != nil {
            self.isTranslucent = userDefaults.bool(forKey: Self.translucentStorageKey)
        } else {
            self.isTranslucent = defaultTranslucent
        }

        if let storedVariantRawValue = userDefaults.string(forKey: Self.iconVariantStorageKey),
           let storedVariant = KubaiLineVariant(rawValue: storedVariantRawValue)
        {
            self.iconVariant = storedVariant
        } else {
            self.iconVariant = defaultIconVariant
        }

        if userDefaults.object(forKey: Self.canvasDotsStorageKey) != nil {
            self.showsCanvasDots = userDefaults.bool(forKey: Self.canvasDotsStorageKey)
        } else {
            self.showsCanvasDots = defaultShowsCanvasDots
        }
    }

    public func applyTheme() {
        applyAppearance(selectedTheme)
    }
}
