import SwiftUI

/// Hairline vertical divider separating control groups inside floating toolbars.
public struct KairoToolbarDivider: View {
    public init() {}

    public var body: some View {
        Rectangle()
            .fill(ColorTokens.borderPrimary)
            .frame(width: BorderTokens.hairlineBorder, height: LayoutTokens.Controls.dividerHeight)
            .accessibilityHidden(true)
    }
}
