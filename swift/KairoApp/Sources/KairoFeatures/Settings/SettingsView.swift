import SwiftUI
import KairoDesignSystem

/// Tabbed Settings window hosting a bare vertical navigation rail on the left
/// separated by a hairline divider from the active `ColorTokens.secondary` content pane.
public struct SettingsView: View {
    @Bindable var themeModel: ThemeSettingsModel
    @Bindable var updateModel: UpdateSettingsModel
    @Bindable var navigationModel: SettingsNavigationModel
    private let onShowTour: (() -> Void)?

    public init(
        themeModel: ThemeSettingsModel,
        updateModel: UpdateSettingsModel,
        navigationModel: SettingsNavigationModel,
        onShowTour: (() -> Void)? = nil
    ) {
        self.themeModel = themeModel
        self.updateModel = updateModel
        self.navigationModel = navigationModel
        self.onShowTour = onShowTour
    }

    public var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                KairoSegmentedTabs(
                    selection: $navigationModel.selectedTab,
                    options: SettingsTab.segmentOptions,
                    variant: .bare,
                    axis: .vertical
                )
                .padding(.horizontal, LayoutTokens.FloatingPanel.railPadding)
                .padding(.top, LayoutTokens.SettingsPanel.sidebarTopInset)
                .padding(.bottom, SpacingTokens.md)

                Spacer(minLength: 0)
            }
            .frame(width: LayoutTokens.SettingsPanel.sidebarWidth)
            .frame(maxHeight: .infinity)
            .background(ColorTokens.secondary)

            Rectangle()
                .fill(ColorTokens.borderPrimary)
                .frame(width: BorderTokens.hairlineBorder)

            VStack(alignment: .leading, spacing: 0) {
                Text(navigationModel.selectedTab.title)
                    .font(TypographyTokens.settingsPageTitle)
                    .foregroundStyle(ColorTokens.contentPrimary)
                    .padding(.horizontal, SpacingTokens.lg)
                    .padding(.top, SpacingTokens.md)
                    .padding(.bottom, SpacingTokens.md)

                tabContent
            }
            .frame(width: LayoutTokens.SettingsPanel.contentWidth)
            .frame(maxHeight: .infinity, alignment: .topLeading)
            .background(ColorTokens.secondary)
        }
        .frame(height: LayoutTokens.SettingsPanel.windowHeight)
        .ignoresSafeArea(.container, edges: .top)
        .kairoTranslucent(themeModel.isTranslucent)
        .kairoIconVariant(themeModel.iconVariant)
        .kairoCanvasDots(themeModel.showsCanvasDots)
        .overlay {
            KairoTooltipHostView()
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch navigationModel.selectedTab {
        case .general:
            ScrollView(.vertical) {
                SettingsGeneralTabView(updateModel: updateModel)
                    .padding(.horizontal, SpacingTokens.lg)
                    .padding(.bottom, SpacingTokens.lg)
            }
        case .appearance:
            ScrollView(.vertical) {
                SettingsAppearanceTabView(themeModel: themeModel)
                    .padding(.horizontal, SpacingTokens.lg)
                    .padding(.bottom, SpacingTokens.lg)
            }
        case .about:
            ScrollView(.vertical) {
                SettingsAboutTabView(onShowTour: onShowTour)
                    .padding(.horizontal, SpacingTokens.lg)
                    .padding(.bottom, SpacingTokens.lg)
            }
        }
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("SettingsView") {
    let suiteName = "kairo.preview.settings"
    let defaults = UserDefaults(suiteName: suiteName) ?? .standard
    SettingsView(
        themeModel: ThemeSettingsModel(
            userDefaults: defaults,
            applyAppearance: { _ in },
            applyAppIcon: { _ in }
        ),
        updateModel: UpdateSettingsModel(),
        navigationModel: SettingsNavigationModel()
    )
}
#endif
