import SwiftUI

/// Renders a bundled Kubai Icon as a crisp vector template tinted by the active `foregroundStyle`.
public struct KairoIconView: View {
    public let icon: KairoIcon
    public let size: CGFloat

    public init(_ icon: KairoIcon, size: CGFloat = LayoutTokens.Controls.regularIconSize) {
        self.icon = icon
        self.size = size
    }

    public var body: some View {
        if let nsImage = KairoIconCache.shared.image(for: icon) {
            Image(nsImage: nsImage)
                .renderingMode(.template)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        } else {
            Color.clear
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }
}
