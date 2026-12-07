import SwiftUI
import KairoDesignSystem

/// Placeholder tab reserved for upcoming General application settings.
public struct SettingsGeneralTabView: View {
    public init() {}

    public var body: some View {
        VStack(spacing: SpacingTokens.sm) {
            KairoIconView(.settings, size: LayoutTokens.Controls.regularIconSize)
                .foregroundStyle(ColorTokens.contentDimmed)

            Text(SettingsCopy.generalEmptyTitle)
                .font(TypographyTokens.sectionTitle)
                .foregroundStyle(ColorTokens.contentPrimary)

            Text(SettingsCopy.generalEmptyMessage)
                .font(TypographyTokens.inspectorLabel)
                .foregroundStyle(ColorTokens.contentSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
