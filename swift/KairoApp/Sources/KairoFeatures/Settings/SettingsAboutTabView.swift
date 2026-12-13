import Foundation
import SwiftUI
import KairoDesignSystem

/// About Kairo tab presenting app identity, version/build info, license, and open-source credits.
public struct SettingsAboutTabView: View {
    @Environment(\.openURL) private var openURL
    private let onShowTour: (() -> Void)?

    private struct CreditItem: Identifiable {
        let id: String
        let name: String
        let detail: String
        let url: URL?
    }

    public static let websiteURL = URL(string: "https://kairo-records.vercel.app/")
    public static let repositoryURL = URL(string: "https://github.com/Assim-Genshi/Kairo")
    public static let issuesURL = URL(string: "https://github.com/Assim-Genshi/Kairo/issues")
    public static let supportURL = URL(string: "https://kairo-records.vercel.app/support")

    private static let credits: [CreditItem] = [
        CreditItem(
            id: "glide",
            name: "Glide",
            detail: "Core capture, spring motion & Metal engine",
            url: URL(string: "https://github.com/michaelshimeles/glide")
        ),
        CreditItem(
            id: "rec-rs",
            name: "rec-rs",
            detail: "Screen & audio recording pipeline",
            url: URL(string: "https://github.com/michaelshimeles/rec-rs")
        ),
        CreditItem(
            id: "whisper-cpp",
            name: "whisper.cpp",
            detail: "Local speech-to-text captions (MIT)",
            url: URL(string: "https://github.com/ggml-org/whisper.cpp")
        ),
        CreditItem(
            id: "kubai-icons",
            name: "Kubai Icons",
            detail: "Application iconography (MIT)",
            url: URL(string: "https://icons.kubai.design/")
        ),
        CreditItem(
            id: "keyboard-shortcuts",
            name: "KeyboardShortcuts",
            detail: "Global macOS shortcut recorder (MIT)",
            url: URL(string: "https://github.com/sindresorhus/KeyboardShortcuts")
        ),
    ]

    private var formattedVersion: String {
        let raw = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1.0"
        return raw.lowercased().contains("beta") ? raw : "\(raw)-beta"
    }

    private var formattedBuild: String {
        let raw = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return raw.lowercased().hasSuffix("b") ? raw : "\(raw)b"
    }

    public init(onShowTour: (() -> Void)? = nil) {
        self.onShowTour = onShowTour
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            HStack(spacing: SpacingTokens.md) {
                KairoLogoView(size: LayoutTokens.SettingsPanel.aboutLogoSize)
                    .foregroundStyle(ColorTokens.accentPrimary)

                VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
                    HStack(spacing: SpacingTokens.xs) {
                        Text(SettingsCopy.aboutAppName)
                            .font(TypographyTokens.windowTitle)
                            .foregroundStyle(ColorTokens.contentPrimary)

                        Text(SettingsCopy.aboutBetaBadge)
                            .font(TypographyTokens.monoSmall)
                            .foregroundStyle(ColorTokens.accentPrimary)
                            .padding(.horizontal, SpacingTokens.sm)
                            .padding(.vertical, SpacingTokens.xxs)
                            .background(ColorTokens.accentPrimary.opacity(0.14))
                            .clipShape(.rect(cornerRadius: RadiusTokens.pill, style: .continuous))
                    }

                    Text(SettingsCopy.aboutTagline)
                        .font(TypographyTokens.inspectorLabel)
                        .foregroundStyle(ColorTokens.contentSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let onShowTour {
                    Spacer(minLength: SpacingTokens.sm)

                    KairoButton(
                        SettingsCopy.aboutShowTourButtonTitle,
                        icon: .sparkles,
                        variant: .secondary,
                        size: .compact
                    ) {
                        onShowTour()
                    }
                }
            }
            .padding(SpacingTokens.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ColorTokens.primary)
            .clipShape(.rect(cornerRadius: RadiusTokens.md, style: .continuous))
            .kairoReflectionBorder(cornerRadius: RadiusTokens.md)

            KairoInspectorSection(SettingsCopy.aboutVersionSectionTitle, icon: .info) {
                infoRow(SettingsCopy.aboutVersionLabel, value: formattedVersion)
                dividerLine
                infoRow(SettingsCopy.aboutBuildLabel, value: formattedBuild)
                dividerLine
                infoRow(SettingsCopy.aboutPlatformLabel, value: SettingsCopy.aboutPlatformValue)
            }

            KairoInspectorSection(SettingsCopy.aboutLicenseSectionTitle, icon: .bookmark) {
                Text(SettingsCopy.aboutLicenseText)
                    .font(TypographyTokens.inspectorLabel)
                    .foregroundStyle(ColorTokens.contentSecondary)

                HStack(spacing: SpacingTokens.md) {
                    if let websiteURL = Self.websiteURL {
                        externalLink(SettingsCopy.aboutWebsiteLinkTitle, url: websiteURL)
                    }
                    if let repoURL = Self.repositoryURL {
                        externalLink(SettingsCopy.aboutGitHubLinkTitle, url: repoURL)
                    }
                    if let issuesURL = Self.issuesURL {
                        externalLink(SettingsCopy.aboutIssueLinkTitle, url: issuesURL)
                    }
                }
            }

            KairoInspectorSection(SettingsCopy.aboutSupportSectionTitle, icon: .heart) {
                HStack(alignment: .center, spacing: SpacingTokens.md) {
                    Text(SettingsCopy.aboutSupportDescription)
                        .font(TypographyTokens.inspectorLabel)
                        .foregroundStyle(ColorTokens.contentSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: SpacingTokens.md)

                    if let supportURL = Self.supportURL {
                        KairoButton(
                            SettingsCopy.aboutSupportButtonTitle,
                            icon: .heart,
                            variant: .primary,
                            size: .compact
                        ) {
                            openURL(supportURL)
                        }
                    }
                }
            }

            KairoInspectorSection(SettingsCopy.aboutCreditsSectionTitle, icon: .sparkles) {
                ForEach(Array(Self.credits.enumerated()), id: \.element.id) { index, credit in
                    if index > 0 {
                        dividerLine
                    }
                    creditRow(credit)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func infoRow(_ label: String, value: String) -> some View {
        HStack(spacing: SpacingTokens.sm) {
            Text(label)
                .font(TypographyTokens.inspectorLabel)
                .foregroundStyle(ColorTokens.contentSecondary)

            Spacer(minLength: SpacingTokens.sm)

            Text(value)
                .font(TypographyTokens.monoSmall)
                .foregroundStyle(ColorTokens.contentPrimary)
        }
    }

    private func creditRow(_ credit: CreditItem) -> some View {
        HStack(spacing: SpacingTokens.sm) {
            VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
                Text(credit.name)
                    .font(TypographyTokens.controlLabelCompact)
                    .foregroundStyle(ColorTokens.contentPrimary)

                Text(credit.detail)
                    .font(TypographyTokens.caption)
                    .foregroundStyle(ColorTokens.contentDimmed)
            }

            Spacer(minLength: SpacingTokens.sm)

            if let url = credit.url {
                Link(destination: url) {
                    KairoIconView(.externalLink, size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs)
                        .foregroundStyle(ColorTokens.contentSecondary)
                }
                .kairoCursor(.pointingHand)
                .accessibilityLabel(credit.name)
            }
        }
    }

    private func externalLink(_ title: String, url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: SpacingTokens.xs) {
                Text(title)
                    .font(TypographyTokens.controlLabelCompact)
                KairoIconView(.externalLink, size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs)
            }
            .foregroundStyle(ColorTokens.accentPrimary)
        }
        .kairoCursor(.pointingHand)
    }

    private var dividerLine: some View {
        Rectangle()
            .fill(ColorTokens.borderPrimary)
            .frame(height: BorderTokens.hairlineBorder)
    }
}
