import SwiftUI

/// Continuous-corner primary surface card with an external header (title, optional Kubai icon,
/// and optional trailing accessory) and `kairoReflectionBorder` for grouping inspector controls.
public struct KairoInspectorSection<Accessory: View, Content: View>: View {
    private let title: String
    private let icon: KairoIcon?
    private let accessory: Accessory
    private let content: Content

    public init(
        _ title: String,
        icon: KairoIcon? = nil,
        @ViewBuilder accessory: () -> Accessory,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.accessory = accessory()
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.sm) {
            HStack(spacing: SpacingTokens.xs) {
                if let icon {
                    KairoIconView(icon, size: LayoutTokens.Controls.compactIconSize)
                        .foregroundStyle(ColorTokens.contentSecondary)
                }

                Text(title)
                    .font(TypographyTokens.inspectorSectionTitle)
                    .foregroundStyle(ColorTokens.contentPrimary)
                    .lineLimit(1)

                Spacer(minLength: SpacingTokens.xs)

                accessory
            }
            .padding(.horizontal, SpacingTokens.xs)

            VStack(alignment: .leading, spacing: SpacingTokens.sm) {
                content
            }
            .padding(SpacingTokens.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ColorTokens.primary)
            .clipShape(.rect(cornerRadius: RadiusTokens.md, style: .continuous))
            .kairoReflectionBorder(cornerRadius: RadiusTokens.md)
        }
    }
}

public extension KairoInspectorSection where Accessory == EmptyView {
    init(
        _ title: String,
        icon: KairoIcon? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.init(title, icon: icon, accessory: { EmptyView() }, content: content)
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoInspectorSection") {
    @Previewable @State var blur = 12.0
    @Previewable @State var enhance = true

    VStack(alignment: .leading, spacing: SpacingTokens.md) {
        KairoInspectorSection("Background", icon: .sparkles) {
            KairoSlider(
                "Background Blur",
                value: $blur,
                in: 0...30,
                defaultValue: 0,
                format: { String(format: "%.0f px", $0) }
            )
            KairoToggleRow(
                "Enhance Voice",
                subtitle: "Gentle denoise and leveling",
                isOn: $enhance
            )
        }

        KairoInspectorSection("Drop Shadow") {
            KairoSlider(
                "Opacity",
                value: $blur,
                in: 0...30,
                format: { String(format: "%.0f%%", $0) }
            )
        }
    }
    .padding(SpacingTokens.md)
    .frame(width: LayoutTokens.Editor.sidebarContentWidth)
    .background(ColorTokens.sidebarColor)
}
#endif
