import SwiftUI

/// Six-dot (2 columns × 3 rows) drag grip handle for movable floating toolbars.
public struct KairoDragHandle: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    public init() {}

    public var body: some View {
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
    }

    private var dotGrid: some View {
        VStack(spacing: LayoutTokens.Handle.dotSpacing) {
            ForEach(0..<LayoutTokens.Handle.rows, id: \.self) { _ in
                HStack(spacing: LayoutTokens.Handle.dotSpacing) {
                    ForEach(0..<LayoutTokens.Handle.columns, id: \.self) { _ in
                        Circle()
                            .frame(width: LayoutTokens.Handle.dotSize, height: LayoutTokens.Handle.dotSize)
                    }
                }
            }
        }
    }
}

#if DEBUG
#Preview("KairoDragHandle") {
    KairoDragHandle()
        .padding(SpacingTokens.xl)
        .background(ColorTokens.primary)
}
#endif
