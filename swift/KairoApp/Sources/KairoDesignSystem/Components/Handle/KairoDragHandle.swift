import SwiftUI

/// Six-dot (2 columns × 3 rows) drag grip handle for movable floating toolbars
/// and embedded interactive scrubber thumbs.
public struct KairoDragHandle: View {
    private let enablesWindowDrag: Bool
    private let dotSize: CGFloat
    private let dotSpacing: CGFloat
    private let foregroundColor: Color?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    public init() {
        self.enablesWindowDrag = true
        self.dotSize = LayoutTokens.Handle.dotSize
        self.dotSpacing = LayoutTokens.Handle.dotSpacing
        self.foregroundColor = nil
    }

    /// Decorative embedded grip for custom interactive controls (such as the timeline playhead thumb)
    /// that own their own drag gesture instead of moving the host window.
    public init(
        dotSize: CGFloat = LayoutTokens.Handle.compactDotSize,
        dotSpacing: CGFloat = LayoutTokens.Handle.compactDotSpacing,
        foregroundColor: Color
    ) {
        self.enablesWindowDrag = false
        self.dotSize = dotSize
        self.dotSpacing = dotSpacing
        self.foregroundColor = foregroundColor
    }

    public var body: some View {
        if enablesWindowDrag {
            ZStack {
                dotGrid
                    .foregroundStyle(ColorTokens.contentDimmed)
                    .opacity(isHovered ? 0.0 : 1.0)

                dotGrid
                    .foregroundStyle(ColorTokens.contentSecondary)
                    .opacity(isHovered ? 1.0 : 0.0)
            }
            .padding(.leading, LayoutTokens.Handle.horizontalPadding)
            .frame(height: LayoutTokens.Controls.regularHeight)
            .contentShape(.rect(cornerRadius: RadiusTokens.xs, style: .continuous))
            .overlay {
                KairoWindowDragHandleArea { hovering in
                    isHovered = hovering
                }
            }
            .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
            .accessibilityHidden(true)
        } else {
            dotGrid
                .foregroundStyle(foregroundColor ?? ColorTokens.contentSecondary)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    private var dotGrid: some View {
        VStack(spacing: dotSpacing) {
            ForEach(0..<LayoutTokens.Handle.rows, id: \.self) { _ in
                HStack(spacing: dotSpacing) {
                    ForEach(0..<LayoutTokens.Handle.columns, id: \.self) { _ in
                        Circle()
                            .frame(width: dotSize, height: dotSize)
                    }
                }
            }
        }
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoDragHandle") {
    KairoDragHandle()
        .padding(SpacingTokens.xl)
        .background(ColorTokens.primary)
}
#endif
