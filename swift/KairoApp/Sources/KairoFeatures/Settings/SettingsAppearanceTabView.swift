import SwiftUI
import KairoDesignSystem

/// Appearance settings tab housing Theme, Translucent, Canvas Dots, Icon Variant, and App Icon controls.
public struct SettingsAppearanceTabView: View {
    @Bindable var themeModel: ThemeSettingsModel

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

    private static let iconVariantChoices: [(variant: KairoIconVariant, title: String)] = [
        (.outline, SettingsCopy.iconVariantOutline),
        (.lineDuo, SettingsCopy.iconVariantLineDuo),
        (.fill, SettingsCopy.iconVariantFill),
        (.solidTint, SettingsCopy.iconVariantSolidTint),
    ]

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            KairoInspectorSection(SettingsCopy.appearanceInterfaceSectionTitle, icon: .appearance) {
                settingRow(
                    SettingsCopy.themeLabel,
                    description: SettingsCopy.themeDescription
                ) {
                    KairoSegmentedTabs(
                        selection: $themeModel.selectedTheme,
                        options: AppTheme.segmentOptions,
                        size: .compact
                    )
                }

                dividerLine

                settingRow(
                    SettingsCopy.translucentLabel,
                    description: SettingsCopy.translucentDescription
                ) {
                    KairoSegmentedTabs(
                        selection: $themeModel.isTranslucent,
                        options: Self.translucentOptions,
                        size: .compact
                    )
                }

                dividerLine

                settingRow(
                    SettingsCopy.canvasDotsLabel,
                    description: SettingsCopy.canvasDotsDescription
                ) {
                    KairoSegmentedTabs(
                        selection: $themeModel.showsCanvasDots,
                        options: Self.canvasDotsOptions,
                        size: .compact
                    )
                }
            }

            KairoInspectorSection(SettingsCopy.appearanceIconsSectionTitle, icon: .sparkles) {
                chipSection(
                    SettingsCopy.iconVariantLabel,
                    description: SettingsCopy.iconVariantDescription
                ) {
                    LazyVGrid(
                        columns: Self.chipColumns,
                        spacing: SpacingTokens.sm
                    ) {
                        ForEach(Self.iconVariantChoices, id: \.variant) { choice in
                            KairoIconChip(
                                choice.title,
                                icon: .flower,
                                variant: choice.variant,
                                ratio: .fourByThree,
                                titlePlacement: .outside,
                                isSelected: themeModel.iconVariant == choice.variant
                            ) {
                                themeModel.iconVariant = choice.variant
                            }
                        }
                    }
                }

                dividerLine

                chipSection(
                    SettingsCopy.appIconLabel,
                    description: SettingsCopy.appIconDescription
                ) {
                    LazyVGrid(
                        columns: Self.chipColumns,
                        spacing: SpacingTokens.sm
                    ) {
                        ForEach(AppIconStyle.allCases, id: \.self) { style in
                            appIconChip(for: style)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private static let chipColumns = Array(
        repeating: GridItem(.flexible(), spacing: SpacingTokens.sm),
        count: 4
    )

    private func settingRow<Control: View>(
        _ label: String,
        description: String,
        @ViewBuilder control: () -> Control
    ) -> some View {
        HStack(alignment: .center, spacing: SpacingTokens.md) {
            rowHeader(label, description: description)

            Spacer(minLength: SpacingTokens.md)

            control()
        }
        .padding(.vertical, SpacingTokens.xxs)
    }

    private func chipSection<Content: View>(
        _ label: String,
        description: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: SpacingTokens.sm) {
            rowHeader(label, description: description)
            content()
        }
        .padding(.vertical, SpacingTokens.xxs)
    }

    private func rowHeader(_ label: String, description: String) -> some View {
        VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
            Text(label)
                .font(TypographyTokens.controlLabel)
                .foregroundStyle(ColorTokens.contentPrimary)

            Text(description)
                .font(TypographyTokens.caption)
                .foregroundStyle(ColorTokens.contentSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private func appIconChip(for style: AppIconStyle) -> some View {
        let isSelected = themeModel.appIconStyle == style
        switch style {
        case .auto:
            KairoVisualChip(
                style.title,
                ratio: .fourByThree,
                titlePlacement: .outside,
                isSelected: isSelected
            ) {
                themeModel.appIconStyle = .auto
            } content: { _, _ in
                autoAppIconPreview
            }
        case .light:
            appIconVariantChip(style: style, variant: .light, isSelected: isSelected)
        case .lightFlat:
            appIconVariantChip(style: style, variant: .lightFlat, isSelected: isSelected)
        case .dark:
            appIconVariantChip(style: style, variant: .dark, isSelected: isSelected)
        }
    }

    private func appIconVariantChip(
        style: AppIconStyle,
        variant: KairoAppIconVariant,
        isSelected: Bool
    ) -> some View {
        KairoImageChip(
            style.title,
            assetName: "icon_32x32@2x",
            assetFolder: "icons/\(variant.assetName).iconset",
            fallbackIcon: .appWindowMac,
            ratio: .fourByThree,
            titlePlacement: .outside,
            isSelected: isSelected
        ) {
            themeModel.appIconStyle = style
        }
    }

    private var autoAppIconPreview: some View {
        GeometryReader { proxy in
            let lightImage = KairoBrandAssets.appIconPreviewImage(for: .light)
            let darkImage = KairoBrandAssets.appIconPreviewImage(for: .dark)
            let width = proxy.size.width
            let height = proxy.size.height

            ZStack {
                if let lightImage {
                    Image(nsImage: lightImage)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .padding(LayoutTokens.Chip.imageInset)
                        .frame(width: width, height: height)
                        .mask(alignment: .leading) {
                            Rectangle()
                                .frame(width: width * 0.5)
                        }
                }

                if let darkImage {
                    Image(nsImage: darkImage)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .padding(LayoutTokens.Chip.imageInset)
                        .frame(width: width, height: height)
                        .mask(alignment: .trailing) {
                            Rectangle()
                                .frame(width: width * 0.5)
                        }
                }
            }
        }
    }

    private var dividerLine: some View {
        Rectangle()
            .fill(ColorTokens.borderPrimary)
            .frame(height: BorderTokens.hairlineBorder)
    }
}
