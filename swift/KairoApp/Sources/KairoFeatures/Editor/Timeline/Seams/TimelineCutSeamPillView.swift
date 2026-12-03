import SwiftUI
import KairoDesignSystem
import KairoKit

/// Clickable seam badge rendered between two adjacent clips to inspect and configure
/// the cursor-only transition across that cut.
public struct TimelineCutSeamPillView: View {
    private let transition: KairoCursorTransition
    private let isSelected: Bool
    private let onSelect: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    public init(
        transition: KairoCursorTransition,
        isSelected: Bool,
        onSelect: @escaping () -> Void
    ) {
        self.transition = transition
        self.isSelected = isSelected
        self.onSelect = onSelect
    }

    public var body: some View {
        let size = LayoutTokens.Editor.timelineSeamPillSize
        let isGlide = transition.isGlide

        Button(action: onSelect) {
            ZStack {
                RoundedRectangle(cornerRadius: RadiusTokens.xs, style: .continuous)
                    .fill(ColorTokens.primary)

                RoundedRectangle(cornerRadius: RadiusTokens.xs, style: .continuous)
                    .fill(ColorTokens.trackSeam.opacity(isSelected ? 1.0 : (isGlide ? 0.22 : 0.0)))

                RoundedRectangle(cornerRadius: RadiusTokens.xs, style: .continuous)
                    .fill(ColorTokens.secondaryHover.opacity(isHovered && !isSelected ? 1.0 : 0.0))

                KairoIconView(.arrowLeftRight, size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs)
                    .foregroundStyle(
                        isSelected
                            ? Color.white
                            : (isGlide ? ColorTokens.trackSeam : ColorTokens.contentDimmed)
                    )
            }
            .frame(width: size, height: size)
            .overlay {
                RoundedRectangle(cornerRadius: RadiusTokens.xs, style: .continuous)
                    .strokeBorder(
                        isSelected || isGlide ? ColorTokens.borderAccent : ColorTokens.borderPrimary,
                        lineWidth: BorderTokens.hairlineBorder
                    )
            }
            .shadow(color: ColorTokens.shadowControl, radius: 3, y: 1)
        }
        .buttonStyle(.plain)
        .kairoCursor(.pointingHand)
        .onHover { hovering in
            isHovered = hovering
        }
        .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isSelected)
        .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
        .kairoTooltip(
            isGlide
                ? "Cursor glide (\(Int(transition.durationMs))ms) — click to configure"
                : "Hard cursor cut — click to enable smooth cursor glide",
            edge: .top
        )
        .accessibilityLabel(isGlide ? "Cursor Glide Transition" : "Hard Cut Seam")
    }
}
