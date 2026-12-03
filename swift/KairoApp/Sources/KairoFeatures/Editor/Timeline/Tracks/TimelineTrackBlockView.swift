import SwiftUI
import KairoDesignSystem

/// Shared reusable timeline block used across Video Clips, Zooms, Masks, Voice-Overs, and Camera Layouts.
/// Parameterized by `accentColor`, labels, selection state, and optional body-move / edge-trim callbacks.
/// Uses the parent `"timelineContent"` coordinate space so drags stay rock-steady while the block resizes.
public struct TimelineTrackBlockView: View {
    private let accentColor: Color
    private let title: String
    private let subtitle: String?
    private let width: CGFloat
    private let height: CGFloat
    private let isSelected: Bool
    private let isDimmed: Bool
    private let allowsMove: Bool
    private let allowsTrimLeft: Bool
    private let allowsTrimRight: Bool
    private let onSelect: () -> Void
    private let onMoveChanged: ((CGFloat) -> Void)?
    private let onMoveEnded: (() -> Void)?
    private let onTrimLeftChanged: ((CGFloat) -> Void)?
    private let onTrimLeftEnded: (() -> Void)?
    private let onTrimRightChanged: ((CGFloat) -> Void)?
    private let onTrimRightEnded: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false
    @State private var isDraggingBody = false
    @State private var isDraggingLeft = false
    @State private var isDraggingRight = false

    public init(
        accentColor: Color,
        title: String,
        subtitle: String? = nil,
        width: CGFloat,
        height: CGFloat,
        isSelected: Bool,
        isDimmed: Bool = false,
        allowsMove: Bool = false,
        allowsTrimLeft: Bool = true,
        allowsTrimRight: Bool = true,
        onSelect: @escaping () -> Void,
        onMoveChanged: ((CGFloat) -> Void)? = nil,
        onMoveEnded: (() -> Void)? = nil,
        onTrimLeftChanged: ((CGFloat) -> Void)? = nil,
        onTrimLeftEnded: (() -> Void)? = nil,
        onTrimRightChanged: ((CGFloat) -> Void)? = nil,
        onTrimRightEnded: (() -> Void)? = nil
    ) {
        self.accentColor = accentColor
        self.title = title
        self.subtitle = subtitle
        self.width = max(LayoutTokens.Editor.timelineBlockMinWidth, width)
        self.height = height
        self.isSelected = isSelected
        self.isDimmed = isDimmed
        self.allowsMove = allowsMove
        self.allowsTrimLeft = allowsTrimLeft
        self.allowsTrimRight = allowsTrimRight
        self.onSelect = onSelect
        self.onMoveChanged = onMoveChanged
        self.onMoveEnded = onMoveEnded
        self.onTrimLeftChanged = onTrimLeftChanged
        self.onTrimLeftEnded = onTrimLeftEnded
        self.onTrimRightChanged = onTrimRightChanged
        self.onTrimRightEnded = onTrimRightEnded
    }

    private var showsHandles: Bool {
        width >= LayoutTokens.Editor.timelineHandleWidth * 3 && (isHovered || isSelected || isDraggingLeft || isDraggingRight)
    }

    public var body: some View {
        let cornerRadius = RadiusTokens.xs
        let handleWidth = min(LayoutTokens.Editor.timelineHandleWidth, width * 0.25)

        ZStack {
            // Base fill + anti-blink solid color opacity states
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(accentColor.opacity(isSelected ? 0.34 : 0.20))

            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(accentColor.opacity(isHovered && !isSelected ? 0.12 : 0.0))

            // Label content
            if width >= 28 {
                HStack(spacing: SpacingTokens.xs) {
                    Text(title)
                        .font(TypographyTokens.monoSmall)
                        .foregroundStyle(ColorTokens.contentPrimary)
                        .lineLimit(1)

                    if let subtitle, width >= 84 {
                        Text(subtitle)
                            .font(TypographyTokens.caption)
                            .foregroundStyle(ColorTokens.contentSecondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, SpacingTokens.sm)
                .allowsHitTesting(false)
            }

            // Left & right trim handles
            HStack(spacing: 0) {
                if allowsTrimLeft, onTrimLeftChanged != nil {
                    trimHandle(isActive: isDraggingLeft)
                        .frame(width: handleWidth, height: height)
                        .contentShape(.rect)
                        .kairoCursor(.resizeLeftRight)
                        .highPriorityGesture(
                            DragGesture(minimumDistance: 1, coordinateSpace: .named("timelineContent"))
                                .onChanged { value in
                                    if !isDraggingLeft {
                                        isDraggingLeft = true
                                        onSelect()
                                    }
                                    onTrimLeftChanged?(value.translation.width)
                                }
                                .onEnded { _ in
                                    isDraggingLeft = false
                                    onTrimLeftEnded?()
                                }
                        )
                }

                Spacer(minLength: 0)

                if allowsTrimRight, onTrimRightChanged != nil {
                    trimHandle(isActive: isDraggingRight)
                        .frame(width: handleWidth, height: height)
                        .contentShape(.rect)
                        .kairoCursor(.resizeLeftRight)
                        .highPriorityGesture(
                            DragGesture(minimumDistance: 1, coordinateSpace: .named("timelineContent"))
                                .onChanged { value in
                                    if !isDraggingRight {
                                        isDraggingRight = true
                                        onSelect()
                                    }
                                    onTrimRightChanged?(value.translation.width)
                                }
                                .onEnded { _ in
                                    isDraggingRight = false
                                    onTrimRightEnded?()
                                }
                        )
                }
            }
        }
        .frame(width: width, height: height)
        .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    isSelected ? accentColor : accentColor.opacity(0.55),
                    lineWidth: isSelected ? 1.5 : BorderTokens.hairlineBorder
                )
        }
        .opacity(isDimmed ? OpacityTokens.disabled : 1.0)
        .contentShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        .onTapGesture {
            onSelect()
        }
        .gesture(
            DragGesture(minimumDistance: 3, coordinateSpace: .named("timelineContent"))
                .onChanged { value in
                    guard allowsMove, let onMoveChanged else { return }
                    if !isDraggingBody {
                        isDraggingBody = true
                        onSelect()
                    }
                    onMoveChanged(value.translation.width)
                }
                .onEnded { _ in
                    guard isDraggingBody else { return }
                    isDraggingBody = false
                    onMoveEnded?()
                }
        )
        .onHover { hovering in
            isHovered = hovering
        }
        .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
        .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isSelected)
    }

    private func trimHandle(isActive: Bool) -> some View {
        ZStack {
            Rectangle()
                .fill(accentColor.opacity(isActive ? 0.5 : (showsHandles ? 0.25 : 0.0)))

            Capsule(style: .continuous)
                .fill(Color.white.opacity(showsHandles || isActive ? 0.9 : 0.0))
                .frame(width: 2, height: min(14, height * 0.45))
        }
    }
}
