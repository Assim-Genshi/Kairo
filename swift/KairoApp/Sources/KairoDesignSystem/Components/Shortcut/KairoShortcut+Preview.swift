#if DEBUG && !KAIRO_SKIP_PREVIEWS
import SwiftUI

#Preview("KairoShortcutView — Light") {
    KairoShortcutPreviewHarness()
        .preferredColorScheme(.light)
}

#Preview("KairoShortcutView — Dark") {
    KairoShortcutPreviewHarness()
        .preferredColorScheme(.dark)
}

private struct KairoShortcutPreviewHarness: View {
    private static let samples: [(title: String, shortcut: String)] = [
        ("Split Clip", "⌘B"),
        ("Undo", "⌘Z"),
        ("Redo", "⌘⇧Z"),
        ("Export", "⌘E"),
        ("Dismiss", "Esc"),
        ("Step Back", "Page Up"),
        ("Refresh", "F5"),
    ]

    var body: some View {
        ZStack {
            KairoCanvasBackground()
            card
        }
        .frame(width: 720, height: 520)
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.xl) {
            VStack(alignment: .leading, spacing: SpacingTokens.xs) {
                Text("Shortcut")
                    .font(TypographyTokens.windowTitle)
                    .foregroundStyle(ColorTokens.contentPrimary)

                Text("One key cap system, two proportional sizes derived from cap height.")
                    .font(TypographyTokens.inspectorLabel)
                    .foregroundStyle(ColorTokens.contentSecondary)
            }

            VStack(alignment: .leading, spacing: SpacingTokens.md) {
                columnsHeader

                ForEach(Self.samples, id: \.shortcut) { sample in
                    sampleRow(sample)
                }
            }

            Rectangle()
                .fill(ColorTokens.borderPrimary)
                .frame(height: BorderTokens.hairlineBorder)

            VStack(alignment: .leading, spacing: SpacingTokens.md) {
                sectionLabel("In the tooltip")

                HStack(spacing: SpacingTokens.lg) {
                    KairoTooltipView("Split", shortcut: "⌘B")
                    KairoTooltipView("Export", shortcut: "⌘E")
                    KairoTooltipView(shortcut: "⌘⇧Z")
                }
            }
        }
        .padding(SpacingTokens.xl)
        .frame(width: 560, alignment: .leading)
        .background(cardSurface)
    }

    private var columnsHeader: some View {
        HStack(spacing: SpacingTokens.xl) {
            sectionLabel("Action")
                .frame(width: 130, alignment: .leading)

            sectionLabel("Standard")
                .frame(width: 96, alignment: .leading)

            sectionLabel("Compact")
                .frame(width: 80, alignment: .leading)
        }
    }

    private func sampleRow(_ sample: (title: String, shortcut: String)) -> some View {
        HStack(spacing: SpacingTokens.xl) {
            Text(sample.title)
                .font(TypographyTokens.inspectorLabel)
                .foregroundStyle(ColorTokens.contentSecondary)
                .frame(width: 130, alignment: .leading)

            KairoShortcutView(sample.shortcut, size: .standard)
                .frame(width: 96, alignment: .leading)

            KairoShortcutView(sample.shortcut, size: .compact)
                .frame(width: 80, alignment: .leading)
        }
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
