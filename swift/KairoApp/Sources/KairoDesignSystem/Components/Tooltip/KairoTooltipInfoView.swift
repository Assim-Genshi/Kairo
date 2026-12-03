import SwiftUI

/// The informational label shown on the leading side of `KairoTooltipView`.
struct KairoTooltipInfoView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(TypographyTokens.tooltipLabel)
            .foregroundStyle(ColorTokens.contentSecondary)
            .lineLimit(1)
    }
}
