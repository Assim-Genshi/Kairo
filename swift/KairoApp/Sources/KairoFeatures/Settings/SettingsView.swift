import SwiftUI
import KairoDesignSystem

/// Settings panel content displaying Kairo's theme switcher.
public struct SettingsView: View {
    @Bindable var themeModel: ThemeSettingsModel
    @Environment(\.colorScheme) private var colorScheme

    public init(themeModel: ThemeSettingsModel) {
        self.themeModel = themeModel
    }

    private static let translucentOptions: [KairoSegmentOption<Bool>] = [
        KairoSegmentOption(value: false, title: SettingsCopy.translucentOff),
        KairoSegmentOption(value: true, title: SettingsCopy.translucentOn),
    ]

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.Stack.relaxed) {
            HStack(spacing: SpacingTokens.Stack.relaxed) {
                Text(SettingsCopy.themeLabel)
                    .font(TypographyTokens.controlLabel)
                    .foregroundStyle(ColorTokens.contentPrimary)

                Spacer(minLength: SpacingTokens.Stack.relaxed)

                KairoSegmentedTabs(
                    selection: $themeModel.selectedTheme,
                    options: AppTheme.segmentOptions
                )
            }

            HStack(spacing: SpacingTokens.Stack.relaxed) {
                Text(SettingsCopy.translucentLabel)
                    .font(TypographyTokens.controlLabel)
                    .foregroundStyle(ColorTokens.contentPrimary)

                Spacer(minLength: SpacingTokens.Stack.relaxed)

                KairoSegmentedTabs(
                    selection: $themeModel.isTranslucent,
                    options: Self.translucentOptions
                )
            }
        }
        .padding(SpacingTokens.Screen.windowMargin)
        .frame(width: LayoutTokens.SettingsPanel.contentWidth)
        .background(ColorTokens.primary.ignoresSafeArea())
        .kairoTranslucent(themeModel.isTranslucent)
    }
}

#if DEBUG
#Preview("SettingsView") {
    let suiteName = "kairo.preview.settings"
    let defaults = UserDefaults(suiteName: suiteName) ?? .standard
    SettingsView(themeModel: ThemeSettingsModel(userDefaults: defaults, applyAppearance: { _ in }))
}
#endif
