import SwiftUI

public extension View {
    /// Styles a container as a floating workspace island with continuous rounded corners,
    /// a `BorderTokens.hairlineBorder` reflection border, and a soft floating shadow.
    func kairoFloatingPanel(
        background: Color = ColorTokens.sidebarColor,
        cornerRadius: CGFloat = LayoutTokens.FloatingPanel.cornerRadius
    ) -> some View {
        self
            .background(background)
            .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
            .kairoReflectionBorder(cornerRadius: cornerRadius)
            .shadow(
                color: ColorTokens.shadowFloatingPanel,
                radius: ShadowTokens.floatingPanelBlur,
                y: ShadowTokens.floatingPanelOffsetY
            )
    }
}

#if DEBUG
#Preview("KairoFloatingPanel") {
    @Previewable @State var tab = "canvas"
    @Previewable @State var blur = 10.0

    HStack(spacing: LayoutTokens.FloatingPanel.panelGap) {
        KairoSegmentedTabs(
            selection: $tab,
            options: [
                KairoSegmentOption(value: "canvas", title: "Canvas", icon: .image),
                KairoSegmentOption(value: "cursor", title: "Cursor", icon: .pointer),
                KairoSegmentOption(value: "camera", title: "Camera", icon: .camera),
            ],
            variant: .bare,
            axis: .vertical
        )
        .padding(LayoutTokens.FloatingPanel.railPadding)
        .frame(width: LayoutTokens.Editor.sidebarRailWidth)
        .frame(maxHeight: .infinity, alignment: .top)
        .kairoFloatingPanel()

        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            KairoInspectorSection("Background") {
                KairoSlider(
                    "Blur",
                    value: $blur,
                    in: 0...30,
                    format: { String(format: "%.0f px", $0) }
                )
            }
            Spacer(minLength: 0)
        }
        .padding(LayoutTokens.FloatingPanel.contentPadding)
        .frame(width: LayoutTokens.Editor.sidebarContentWidth)
        .frame(maxHeight: .infinity)
        .kairoFloatingPanel()
    }
    .padding(LayoutTokens.FloatingPanel.outerPadding)
    .frame(height: 360)
    .background(ColorTokens.editorStageBackground)
}
#endif
