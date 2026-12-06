#if DEBUG && !KAIRO_SKIP_PREVIEWS
import SwiftUI

#Preview("KairoTooltip — Light") {
    KairoTooltipPreviewHarness()
        .preferredColorScheme(.light)
}

#Preview("KairoTooltip — Dark") {
    KairoTooltipPreviewHarness()
        .preferredColorScheme(.dark)
}

private struct KairoTooltipPreviewHarness: View {
    var body: some View {
        ZStack {
            KairoCanvasBackground()
            card
            KairoTooltipHostView()
        }
        .frame(width: 780, height: 520)
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.xl) {
            header
            bubbles
            hint
            anchors
        }
        .padding(SpacingTokens.xl)
        .frame(width: 640, alignment: .leading)
        .background(cardSurface)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.xs) {
            Text("Tooltip")
                .font(TypographyTokens.windowTitle)
                .foregroundStyle(ColorTokens.contentPrimary)

            Text("A capsule bubble with an optional label and compact shortcut key caps.")
                .font(TypographyTokens.inspectorLabel)
                .foregroundStyle(ColorTokens.contentSecondary)
        }
    }

    private var bubbles: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            sectionLabel("Bubble anatomy")

            HStack(spacing: SpacingTokens.lg) {
                KairoTooltipView("Split", shortcut: "⌘B")
                KairoTooltipView("Export", shortcut: "⌘E")
                KairoTooltipView("Inspector Settings")
                KairoTooltipView(shortcut: "⌘⇧Z")
            }
        }
    }

    private var hint: some View {
        Text("Hover an anchor to verify the dwell delay, edge-anchored scale transition, and window clamping.")
            .font(TypographyTokens.caption)
            .foregroundStyle(ColorTokens.contentDimmed)
    }

    private var anchors: some View {
        HStack(alignment: .top, spacing: SpacingTokens.md) {
            anchor("Top", text: "Split", shortcut: "⌘B", edge: .top)
            anchor("Bottom", text: "Save", shortcut: "⌘S", edge: .bottom)
            anchor("Leading", text: "Library", shortcut: "⌘L", edge: .leading)
            anchor("Trailing", text: "Export", shortcut: "⌘E", edge: .trailing)
            anchor("Text only", text: "Toggle Loop", shortcut: nil, edge: .bottom)
            anchor("Shortcut only", text: nil, shortcut: "⌘,", edge: .bottom)
        }
    }

    private func anchor(
        _ title: String,
        text: String?,
        shortcut: String?,
        edge: KairoTooltipEdge
    ) -> some View {
        KairoButton(title, variant: .secondary, size: .compact) {}
            .kairoTooltip(text, shortcut: shortcut, edge: edge)
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(TypographyTokens.monoSmall)
            .foregroundStyle(ColorTokens.contentDimmed)
            .textCase(.uppercase)
    }

    private var cardSurface: some View {
        RoundedRectangle(cornerRadius: RadiusTokens.card, style: .continuous)
            .fill(ColorTokens.primary)
            .kairoReflectionBorder(cornerRadius: RadiusTokens.card)
            .shadow(
                color: ColorTokens.shadowToolbar,
                radius: ShadowTokens.toolbarBlur,
                y: ShadowTokens.toolbarOffsetY
            )
    }
}
#endif
