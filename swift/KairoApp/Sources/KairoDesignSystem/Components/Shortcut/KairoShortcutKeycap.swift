import SwiftUI

/// A single key cap rendered inside `KairoShortcutView`.
///
/// The label sits in a nested cap filled with `ColorTokens.hoverWash`. The outer
/// shell uses `ColorTokens.borderPrimary` at `BorderTokens.hairlineBorder` on the
/// top/sides and twice that thickness along the bottom edge, reading as the physical
/// side of a key. Both corner radii derive from the cap size so the nested shapes
/// stay concentric.
struct KairoShortcutKeycap: View {
    let key: String
    let size: KairoShortcutSize

    private var shellWidth: CGFloat { BorderTokens.hairlineBorder }

    /// Bottom edge is twice the hairline so the cap reads like a physical key.
    private var bottomShellWidth: CGFloat { shellWidth * 2 }

    private var contentHeight: CGFloat { size.keyHeight - shellWidth - bottomShellWidth }

    private var shellCornerRadius: CGFloat { size.cornerRadius }

    private var contentCornerRadius: CGFloat { max(shellCornerRadius - shellWidth, 0) }

    var body: some View {
        Text(key)
            .font(size.font)
            .foregroundStyle(ColorTokens.contentPrimary)
            .lineLimit(1)
            .padding(.horizontal, size.horizontalPadding)
            .frame(height: contentHeight)
            .background {
                RoundedRectangle(cornerRadius: contentCornerRadius, style: .continuous)
                    .fill(ColorTokens.hoverWash)
            }
            .padding(.top, shellWidth)
            .padding(.horizontal, shellWidth)
            .padding(.bottom, bottomShellWidth)
            .background {
                RoundedRectangle(cornerRadius: shellCornerRadius, style: .continuous)
                    .fill(ColorTokens.borderPrimary)
            }
    }
}
