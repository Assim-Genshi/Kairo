import SwiftUI

/// Double-line vertical divider separating control groups inside floating toolbars:
/// the primary divider line on the left and a lighter highlight line immediately to its right.
public struct KairoToolbarDivider: View {
    @Environment(\.kairoIsTranslucent) private var isTranslucent

    public init() {}

    public var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(ColorTokens.borderPrimary)
                .frame(width: BorderTokens.dividerLine, height: LayoutTokens.Controls.dividerHeight)

            Rectangle()
                .fill(isTranslucent ? ColorTokens.borderHighlightTranslucent : ColorTokens.borderHighlight)
                .frame(width: BorderTokens.dividerLine, height: LayoutTokens.Controls.dividerHeight)
        }
        .accessibilityHidden(true)
    }
}
