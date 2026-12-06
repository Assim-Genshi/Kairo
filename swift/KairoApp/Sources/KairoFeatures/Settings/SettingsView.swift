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

    private static let canvasDotsOptions: [KairoSegmentOption<Bool>] = [
        KairoSegmentOption(value: false, title: SettingsCopy.canvasDotsOff),
        KairoSegmentOption(value: true, title: SettingsCopy.canvasDotsOn),
    ]

    private static let iconVariantOptions: [KairoSegmentOption<KubaiLineVariant>] = [
        KairoSegmentOption(value: .outline, title: SettingsCopy.iconVariantOutline),
        KairoSegmentOption(value: .lineDuo, title: SettingsCopy.iconVariantLineDuo),
        KairoSegmentOption(value: .fill, title: SettingsCopy.iconVariantFill),
        KairoSegmentOption(value: .solidTint, title: SettingsCopy.iconVariantSolidTint),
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

            HStack(spacing: SpacingTokens.Stack.relaxed) {
                Text(SettingsCopy.canvasDotsLabel)
                    .font(TypographyTokens.controlLabel)
                    .foregroundStyle(ColorTokens.contentPrimary)

                Spacer(minLength: SpacingTokens.Stack.relaxed)

                KairoSegmentedTabs(
                    selection: $themeModel.showsCanvasDots,
                    options: Self.canvasDotsOptions
                )
            }

            HStack(spacing: SpacingTokens.Stack.relaxed) {
                Text(SettingsCopy.iconVariantLabel)
                    .font(TypographyTokens.controlLabel)
                    .foregroundStyle(ColorTokens.contentPrimary)

                Spacer(minLength: SpacingTokens.Stack.relaxed)

                KairoSegmentedTabs(
                    selection: $themeModel.iconVariant,
                    options: Self.iconVariantOptions
                )
            }

            HStack(spacing: SpacingTokens.Stack.relaxed) {
                Text(SettingsCopy.appIconLabel)
                    .font(TypographyTokens.controlLabel)
                    .foregroundStyle(ColorTokens.contentPrimary)

                Spacer(minLength: SpacingTokens.Stack.relaxed)

                KairoSegmentedTabs(
                    selection: $themeModel.appIconStyle,
                    options: AppIconStyle.segmentOptions
                )
            }
        }
        .padding(SpacingTokens.Screen.windowMargin)
        .frame(width: LayoutTokens.SettingsPanel.contentWidth)
        .background(ColorTokens.primary.ignoresSafeArea())
        .kairoTranslucent(themeModel.isTranslucent)
        .kairoIconVariant(themeModel.iconVariant)
        .kairoCanvasDots(themeModel.showsCanvasDots)
        .overlay {
            KairoTooltipHostView()
        }
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("SettingsView") {
    let suiteName = "kairo.preview.settings"
    let defaults = UserDefaults(suiteName: suiteName) ?? .standard
    SettingsView(themeModel: ThemeSettingsModel(
        userDefaults: defaults,
        applyAppearance: { _ in },
        applyAppIcon: { _ in }
    ))
}
#endif
