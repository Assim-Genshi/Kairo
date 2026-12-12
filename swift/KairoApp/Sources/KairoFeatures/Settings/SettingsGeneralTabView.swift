import SwiftUI
import KairoDesignSystem

/// General settings tab housing automatic update preferences and manual update checks.
public struct SettingsGeneralTabView: View {
    @Bindable var updateModel: UpdateSettingsModel

    public init(updateModel: UpdateSettingsModel) {
        self.updateModel = updateModel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            KairoInspectorSection(SettingsCopy.generalUpdatesSectionTitle, icon: .download) {
                KairoToggleRow(
                    SettingsCopy.updatesAutoCheckLabel,
                    subtitle: SettingsCopy.updatesAutoCheckDescription,
                    isOn: $updateModel.automaticallyChecksForUpdates
                )
                .disabled(!updateModel.isConfigured)

                dividerLine

                KairoToggleRow(
                    SettingsCopy.updatesAutoDownloadLabel,
                    subtitle: SettingsCopy.updatesAutoDownloadDescription,
                    isOn: $updateModel.automaticallyDownloadsUpdates
                )
                .disabled(!updateModel.isConfigured || !updateModel.automaticallyChecksForUpdates)

                dividerLine

                HStack(alignment: .center, spacing: SpacingTokens.md) {
                    VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
                        Text(SettingsCopy.updatesCheckNowLabel)
                            .font(TypographyTokens.controlLabel)
                            .foregroundStyle(ColorTokens.contentPrimary)

                        Text(statusSubtitle)
                            .font(TypographyTokens.caption)
                            .foregroundStyle(ColorTokens.contentSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: SpacingTokens.md)

                    KairoButton(
                        SettingsCopy.updatesCheckNowButton,
                        icon: .download,
                        variant: .secondary,
                        size: .compact
                    ) {
                        updateModel.checkForUpdates()
                    }
                    .disabled(!updateModel.canCheckForUpdates)
                }
                .padding(.vertical, SpacingTokens.xxs)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var statusSubtitle: String {
        guard updateModel.isConfigured else {
            return SettingsCopy.updatesUnconfiguredStatus
        }
        if let date = updateModel.lastUpdateCheckDate {
            return "Last checked \(date.formatted(date: .abbreviated, time: .shortened))"
        }
        return SettingsCopy.updatesNeverCheckedStatus
    }

    private var dividerLine: some View {
        Rectangle()
            .fill(ColorTokens.borderPrimary)
            .frame(height: BorderTokens.hairlineBorder)
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("SettingsGeneralTabView") {
    SettingsGeneralTabView(updateModel: UpdateSettingsModel())
        .padding(SpacingTokens.lg)
        .frame(width: LayoutTokens.SettingsPanel.contentWidth)
        .background(ColorTokens.secondary)
}
#endif
