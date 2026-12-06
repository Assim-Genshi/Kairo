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
    public static let appIconStyleStorageKey = "kairo.settings.appIconStyle"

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

    public var appIconStyle: AppIconStyle {
        didSet {
            guard appIconStyle != oldValue else { return }
            userDefaults.set(appIconStyle.rawValue, forKey: Self.appIconStyleStorageKey)
            applyAppIcon()
        }
    }

    /// Concrete bundled `.icns` variant currently resolved from `appIconStyle` and `selectedTheme`.
    public var resolvedAppIconVariant: KairoAppIconVariant {
        appIconStyle.resolvedVariant(for: selectedTheme, systemIsDark: resolveSystemIsDark())
    }

    @ObservationIgnored
    private let userDefaults: UserDefaults

    @ObservationIgnored
    private let applyAppearance: (AppTheme) -> Void

    @ObservationIgnored
    private let applyAppIconHandler: (KairoAppIconVariant) -> Void

    @ObservationIgnored
    private let resolveSystemIsDark: () -> Bool

    @ObservationIgnored
    private let observesSystemAppearance: Bool

    @ObservationIgnored
    private var appearanceObservation: NSKeyValueObservation?

    public init(
        userDefaults: UserDefaults = .standard,
        defaultTheme: AppTheme = .system,
        defaultTranslucent: Bool = false,
        defaultIconVariant: KubaiLineVariant = .fill,
        defaultShowsCanvasDots: Bool = true,
        defaultAppIconStyle: AppIconStyle = .auto,
        applyAppearance: ((AppTheme) -> Void)? = nil,
        applyAppIcon: ((KairoAppIconVariant) -> Void)? = nil,
        resolveSystemIsDark: (() -> Bool)? = nil
    ) {
        self.userDefaults = userDefaults
        self.applyAppearance = applyAppearance ?? { theme in
            NSApp?.appearance = theme.nsAppearance
        }
        self.observesSystemAppearance = (applyAppIcon == nil)
        if let applyAppIcon {
            self.applyAppIconHandler = applyAppIcon
        } else {
            var lastAppliedVariant: KairoAppIconVariant?
            self.applyAppIconHandler = { variant in
                guard variant != lastAppliedVariant,
                      let app = NSApp,
                      let image = KairoBrandAssets.appIconImage(for: variant)
                else {
                    return
                }
                lastAppliedVariant = variant
                app.applicationIconImage = image
            }
        }
        self.resolveSystemIsDark = resolveSystemIsDark ?? {
            NSApp?.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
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

        if let storedIconRawValue = userDefaults.string(forKey: Self.appIconStyleStorageKey),
           let storedIconStyle = AppIconStyle(rawValue: storedIconRawValue)
        {
            self.appIconStyle = storedIconStyle
        } else {
            self.appIconStyle = defaultAppIconStyle
        }
    }

    deinit {
        appearanceObservation?.invalidate()
    }

    public func applyTheme() {
        applyAppearance(selectedTheme)
        installAppearanceObserverIfNeeded()
        applyAppIcon()
    }

    public func applyAppIcon() {
        applyAppIconHandler(resolvedAppIconVariant)
    }

    private func installAppearanceObserverIfNeeded() {
        guard observesSystemAppearance, appearanceObservation == nil, let app = NSApp else {
            return
        }
        appearanceObservation = app.observe(\.effectiveAppearance, options: [.new]) { [weak self] _, _ in
            Task { @MainActor [weak self] in
                guard let self, self.appIconStyle == .auto else { return }
                self.applyAppIcon()
            }
        }
    }
}
