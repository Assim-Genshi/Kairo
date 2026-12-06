import SwiftUI
import KairoDesignSystem
import KairoKit

/// Squircle seam badge centered cleanly inside the visual cut gap between two adjacent video clips
/// to inspect and configure the cursor-only transition across that cut.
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
        let shape = RoundedRectangle(cornerRadius: RadiusTokens.xs, style: .continuous)

        Button(action: onSelect) {
            ZStack {
                shape
                    .fill(ColorTokens.contentDimmed)

                shape
                    .fill(ColorTokens.trackSeam.opacity(isSelected ? 1.0 : 0.0))

                shape
                    .fill(ColorTokens.hoverWash.opacity(isHovered && !isSelected ? 1.0 : 0.0))

                KairoIconView(.film, size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs - 2)
                    .foregroundStyle(Color.white)
            }
            .frame(width: size, height: size)
            .overlay {
                ZStack {
                    shape
                        .strokeBorder(
                            ColorTokens.borderPrimary.opacity(isSelected || isGlide ? 0.0 : 1.0),
                            lineWidth: BorderTokens.hairlineBorder
                        )

                    shape
                        .strokeBorder(
                            ColorTokens.borderAccent.opacity(isSelected || isGlide ? 1.0 : 0.0),
                            lineWidth: BorderTokens.hairlineBorder
                        )
                }
                .allowsHitTesting(false)
            }
            .shadow(
                color: ColorTokens.shadowControl,
                radius: ShadowTokens.controlBlur,
                y: ShadowTokens.controlOffsetY
            )
        }
        .buttonStyle(.plain)
        .contentShape(shape)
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
