import SwiftUI
import KairoDesignSystem

/// Shared reusable timeline block used across Zooms, Masks, Voice-Overs, and Camera Layouts.
/// Uses disjoint sibling hit zones (left trim handle | draggable body | right trim handle)
/// so body moves can never trigger edge trims or conflict with tap-to-select.
public struct TimelineTrackBlockView: View {
    private enum DragMode {
        case move
        case trimLeft
        case trimRight
    }

    private let accentColor: Color
    private let selectedBorderColor: Color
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
    private let onMoveBegan: (() -> Void)?
    private let onMoveChanged: ((CGFloat) -> Void)?
    private let onMoveEnded: (() -> Void)?
    private let onTrimLeftBegan: (() -> Void)?
    private let onTrimLeftChanged: ((CGFloat) -> Void)?
    private let onTrimLeftEnded: (() -> Void)?
    private let onTrimRightBegan: (() -> Void)?
    private let onTrimRightChanged: ((CGFloat) -> Void)?
    private let onTrimRightEnded: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false
    @State private var activeDragMode: DragMode?

    public init(
        accentColor: Color,
        selectedBorderColor: Color? = nil,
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
        onMoveBegan: (() -> Void)? = nil,
        onMoveChanged: ((CGFloat) -> Void)? = nil,
        onMoveEnded: (() -> Void)? = nil,
        onTrimLeftBegan: (() -> Void)? = nil,
        onTrimLeftChanged: ((CGFloat) -> Void)? = nil,
        onTrimLeftEnded: (() -> Void)? = nil,
        onTrimRightBegan: (() -> Void)? = nil,
        onTrimRightChanged: ((CGFloat) -> Void)? = nil,
        onTrimRightEnded: (() -> Void)? = nil
    ) {
        self.accentColor = accentColor
        self.selectedBorderColor = selectedBorderColor ?? accentColor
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
        self.onMoveBegan = onMoveBegan
        self.onMoveChanged = onMoveChanged
        self.onMoveEnded = onMoveEnded
        self.onTrimLeftBegan = onTrimLeftBegan
        self.onTrimLeftChanged = onTrimLeftChanged
        self.onTrimLeftEnded = onTrimLeftEnded
        self.onTrimRightBegan = onTrimRightBegan
        self.onTrimRightChanged = onTrimRightChanged
        self.onTrimRightEnded = onTrimRightEnded
    }

    private var canShowTrimHandles: Bool {
        width >= LayoutTokens.Editor.timelineHandleWidth * 3
    }

    private var showsHandles: Bool {
        canShowTrimHandles
            && (isHovered || isSelected || activeDragMode == .trimLeft || activeDragMode == .trimRight)
    }

    private var bodyCursor: KairoCursor {
        guard allowsMove else { return .pointingHand }
        return activeDragMode == .move ? .closedHand : .openHand
    }

    public var body: some View {
        let cornerRadius = LayoutTokens.Editor.timelineBlockCornerRadius
        let enableLeftTrim = allowsTrimLeft && onTrimLeftChanged != nil && canShowTrimHandles
        let enableRightTrim = allowsTrimRight && onTrimRightChanged != nil && canShowTrimHandles
        let handleWidth = LayoutTokens.Editor.timelineHandleWidth

        ZStack {
            // Solid accent background + anti-blink white hover lift (scoped animation so geometry never lags)
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(accentColor)

                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color.white.opacity(isHovered && !isSelected ? 0.12 : 0.0))
            }
            .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
            .allowsHitTesting(false)

            // High-contrast label content on solid fills
            if width >= 28 {
                HStack(spacing: SpacingTokens.xs) {
                    Text(title)
                        .font(TypographyTokens.monoSmall)
                        .foregroundStyle(Color.white)
                        .lineLimit(1)

                    if let subtitle, width >= 84 {
                        Text(subtitle)
                            .font(TypographyTokens.caption)
                            .foregroundStyle(Color.white.opacity(0.82))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, SpacingTokens.sm)
                .allowsHitTesting(false)
            }

            // Disjoint sibling hit zones: left trim | draggable body | right trim
            HStack(spacing: 0) {
                if enableLeftTrim {
                    trimHandle(isActive: activeDragMode == .trimLeft)
                        .frame(width: handleWidth, height: height)
                        .contentShape(.rect)
                        .kairoCursor(.resizeLeftRight)
                        .gesture(
                            DragGesture(minimumDistance: 0, coordinateSpace: .named("timelineContent"))
                                .onChanged { value in
                                    if activeDragMode == nil {
                                        guard abs(value.translation.width) >= 1 else { return }
                                        activeDragMode = .trimLeft
                                        onSelect()
                                        onTrimLeftBegan?()
                                    }
                                    guard activeDragMode == .trimLeft else { return }
                                    onTrimLeftChanged?(value.translation.width)
                                }
                                .onEnded { _ in
                                    if activeDragMode == .trimLeft {
                                        activeDragMode = nil
                                        onTrimLeftEnded?()
                                    } else {
                                        onSelect()
                                    }
                                }
                        )
                }

                // Middle body region: handles both tap-to-select and body move with zero handle conflict
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(.rect)
                    .kairoCursor(bodyCursor)
                    .gesture(
                        DragGesture(minimumDistance: 0, coordinateSpace: .named("timelineContent"))
                            .onChanged { value in
                                guard allowsMove, let onMoveChanged else { return }
                                if activeDragMode == nil {
                                    guard abs(value.translation.width) >= 3 else { return }
                                    activeDragMode = .move
                                    onSelect()
                                    onMoveBegan?()
                                }
                                guard activeDragMode == .move else { return }
                                onMoveChanged(value.translation.width)
                            }
                            .onEnded { _ in
                                if activeDragMode == .move {
                                    activeDragMode = nil
                                    onMoveEnded?()
                                } else {
                                    onSelect()
                                }
                            }
                    )

                if enableRightTrim {
                    trimHandle(isActive: activeDragMode == .trimRight)
                        .frame(width: handleWidth, height: height)
                        .contentShape(.rect)
                        .kairoCursor(.resizeLeftRight)
                        .gesture(
                            DragGesture(minimumDistance: 0, coordinateSpace: .named("timelineContent"))
                                .onChanged { value in
                                    if activeDragMode == nil {
                                        guard abs(value.translation.width) >= 1 else { return }
                                        activeDragMode = .trimRight
                                        onSelect()
                                        onTrimRightBegan?()
                                    }
                                    guard activeDragMode == .trimRight else { return }
                                    onTrimRightChanged?(value.translation.width)
                                }
                                .onEnded { _ in
                                    if activeDragMode == .trimRight {
                                        activeDragMode = nil
                                        onTrimRightEnded?()
                                    } else {
                                        onSelect()
                                    }
                                }
                        )
                }
            }
        }
        .frame(width: width, height: height)
        .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        .overlay {
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        ColorTokens.borderPrimary.opacity(isSelected ? 0.0 : 1.0),
                        lineWidth: BorderTokens.hairlineBorder
                    )

                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        selectedBorderColor.opacity(isSelected ? 1.0 : 0.0),
                        lineWidth: BorderTokens.selectedBorder
                    )
            }
            .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isSelected)
            .allowsHitTesting(false)
        }
        .opacity(isDimmed ? OpacityTokens.disabled : 1.0)
        .onHover { hovering in
            isHovered = hovering
        }
    }

    private func trimHandle(isActive: Bool) -> some View {
        ZStack {
            Rectangle()
                .fill(Color.black.opacity(isActive ? 0.32 : (showsHandles ? 0.18 : 0.0)))

            Capsule(style: .continuous)
                .fill(Color.white.opacity(showsHandles || isActive ? 0.92 : 0.0))
                .frame(width: 2, height: min(16, height * 0.45))
        }
        .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: showsHandles)
    }
}
