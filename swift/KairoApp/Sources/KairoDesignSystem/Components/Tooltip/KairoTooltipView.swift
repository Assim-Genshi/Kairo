import SwiftUI

/// A floating tooltip pill displaying an informational label on the leading side
/// and/or a compact `KairoShortcutView` on the trailing side.
///
/// The bubble derives its continuous corner radius from its resolved height so it
/// stays capsule-shaped at any content width, styled with Kairo's `ColorTokens.primary`
/// surface, `kairoReflectionBorder`, and tight tooltip shadow.
public struct KairoTooltipView: View {
    /// Informational text shown on the leading side.
    public var text: String?

    /// Keyboard shortcut string shown on the trailing side, rendered with `.compact` key caps.
    public var shortcut: String?

    public init(text: String? = nil, shortcut: String? = nil) {
        self.text = text
        self.shortcut = shortcut
    }

    public init(_ text: String, shortcut: String? = nil) {
        self.text = text
        self.shortcut = shortcut
    }

    public var body: some View {
        HStack(spacing: LayoutTokens.Tooltip.contentSpacing) {
            if let text, !text.isEmpty {
                KairoTooltipInfoView(text: text)
            }

            if let shortcut, !shortcut.isEmpty {
                KairoShortcutView(shortcut, size: .compact)
            }
        }
        .padding(.horizontal, LayoutTokens.Tooltip.paddingHorizontal)
        .padding(.vertical, LayoutTokens.Tooltip.paddingVertical)
        .background {
            bubble
        }
    }

    /// Drawn in the background pass so the capsule corner radius derives from the
    /// resolved bubble height in the same layout pass.
    private var bubble: some View {
        GeometryReader { proxy in
            let cornerRadius = LayoutTokens.Tooltip.cornerRadius(
                forHeight: proxy.size.height
            )

            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(ColorTokens.primary)
                .kairoReflectionBorder(cornerRadius: cornerRadius)
                .shadow(
                    color: ColorTokens.shadowToolbar,
                    radius: ShadowTokens.tooltipBlur,
                    y: ShadowTokens.tooltipOffsetY
                )
        }
    }
}
