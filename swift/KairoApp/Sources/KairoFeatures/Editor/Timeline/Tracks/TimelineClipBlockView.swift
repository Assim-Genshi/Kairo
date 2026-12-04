import CoreGraphics
import SwiftUI
import KairoDesignSystem

/// Video clip block rendered on the main timeline track with a lazily decoded
/// low-resolution first-frame thumbnail, neutral secondary unselected surface,
/// and accent-colored selection border and trim handles.
public struct TimelineClipBlockView: View {
    private let title: String
    private let subtitle: String?
    private let width: CGFloat
    private let height: CGFloat
    private let thumbnailSourceMs: Double
    private let thumbnailAspectRatio: CGFloat
    private let thumbnailLoader: TimelineClipThumbnailLoader
    private let isSelected: Bool
    private let allowsTrimLeft: Bool
    private let allowsTrimRight: Bool
    private let onSelect: () -> Void
    private let onTrimLeftChanged: ((CGFloat) -> Void)?
    private let onTrimLeftEnded: (() -> Void)?
    private let onTrimRightChanged: ((CGFloat) -> Void)?
    private let onTrimRightEnded: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false
    @State private var isDraggingLeft = false
    @State private var isDraggingRight = false
    @State private var thumbnailImage: CGImage?

    public init(
        title: String,
        subtitle: String? = nil,
        width: CGFloat,
        height: CGFloat,
        thumbnailSourceMs: Double,
        thumbnailAspectRatio: CGFloat = 16.0 / 9.0,
        thumbnailLoader: TimelineClipThumbnailLoader,
        isSelected: Bool,
        allowsTrimLeft: Bool = true,
        allowsTrimRight: Bool = true,
        onSelect: @escaping () -> Void,
        onTrimLeftChanged: ((CGFloat) -> Void)? = nil,
        onTrimLeftEnded: (() -> Void)? = nil,
        onTrimRightChanged: ((CGFloat) -> Void)? = nil,
        onTrimRightEnded: (() -> Void)? = nil
    ) {
        self.title = title
        self.subtitle = subtitle
        self.width = max(LayoutTokens.Editor.timelineBlockMinWidth, width)
        self.height = height
        self.thumbnailSourceMs = thumbnailSourceMs
        self.thumbnailAspectRatio = min(max(thumbnailAspectRatio, 1.2), 2.0)
        self.thumbnailLoader = thumbnailLoader
        self.isSelected = isSelected
        self.allowsTrimLeft = allowsTrimLeft
        self.allowsTrimRight = allowsTrimRight
        self.onSelect = onSelect
        self.onTrimLeftChanged = onTrimLeftChanged
        self.onTrimLeftEnded = onTrimLeftEnded
        self.onTrimRightChanged = onTrimRightChanged
        self.onTrimRightEnded = onTrimRightEnded
    }

    private var showsHandles: Bool {
        width >= LayoutTokens.Editor.timelineHandleWidth * 3
            && (isHovered || isSelected || isDraggingLeft || isDraggingRight)
    }

    public var body: some View {
        let cornerRadius = LayoutTokens.Editor.timelineClipCornerRadius
        let inset = LayoutTokens.Editor.timelineClipThumbnailInset
        let thumbnailRadius = LayoutTokens.Editor.timelineClipThumbnailCornerRadius
        let thumbnailHeight = max(0, height - (inset * 2))
        let thumbnailWidth = (thumbnailHeight * thumbnailAspectRatio).rounded()
        let showsThumbnail = width >= thumbnailWidth + (inset * 2) + SpacingTokens.xs
        let showsLabels = showsThumbnail
            ? width >= thumbnailWidth + 60
            : width >= 36
        let handleWidth = min(LayoutTokens.Editor.timelineHandleWidth, width * 0.25)
        let thumbnailBucket = TimelineClipThumbnailLoader.cacheKey(forSourceMs: thumbnailSourceMs)

        ZStack(alignment: .leading) {
            // Unselected secondary base + anti-blink hover and selected accent washes
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(ColorTokens.secondary)

            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(ColorTokens.secondaryHover.opacity(isHovered && !isSelected ? 1.0 : 0.0))

            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(ColorTokens.accentPrimary.opacity(isSelected ? 0.10 : 0.0))

            // Leading single first-frame thumbnail + stacked clip metadata
            HStack(spacing: SpacingTokens.sm) {
                if showsThumbnail {
                    thumbnailBox(
                        width: thumbnailWidth,
                        height: thumbnailHeight,
                        cornerRadius: thumbnailRadius
                    )
                }

                if showsLabels {
                    VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
                        Text(title)
                            .font(TypographyTokens.monoSmall)
                            .foregroundStyle(ColorTokens.contentPrimary)
                            .lineLimit(1)

                        if let subtitle {
                            Text(subtitle)
                                .font(TypographyTokens.caption)
                                .foregroundStyle(ColorTokens.contentSecondary)
                                .lineLimit(1)
                        }
                    }
                    .frame(minWidth: 0, alignment: .leading)
                }

                Spacer(minLength: 0)
            }
            .padding(.leading, showsThumbnail ? inset : SpacingTokens.sm)
            .padding(.trailing, SpacingTokens.sm)
            .allowsHitTesting(false)

            // Left & right accent trim handles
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
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        ColorTokens.borderPrimary.opacity(isSelected ? 0.0 : 1.0),
                        lineWidth: BorderTokens.hairlineBorder
                    )

                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        ColorTokens.accentPrimary.opacity(isSelected ? 1.0 : 0.0),
                        lineWidth: BorderTokens.selectedBorder
                    )
            }
            .allowsHitTesting(false)
        }
        .contentShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        .onTapGesture {
            onSelect()
        }
        .onHover { hovering in
            isHovered = hovering
        }
        .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: isHovered)
        .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isSelected)
        .task(id: thumbnailBucket) {
            let decoded = await thumbnailLoader.thumbnail(forSourceMs: thumbnailSourceMs)
            guard !Task.isCancelled, let decoded else { return }
            if reduceMotion {
                thumbnailImage = decoded
            } else {
                withAnimation(AnimationTokens.fastAnimation) {
                    thumbnailImage = decoded
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(subtitle.map { "\(title), \($0)" } ?? title)
    }

    private func thumbnailBox(width: CGFloat, height: CGFloat, cornerRadius: CGFloat) -> some View {
        ZStack {
            ColorTokens.primary.opacity(0.45)

            KairoIconView(.film, size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs)
                .foregroundStyle(ColorTokens.contentDimmed)
                .opacity(thumbnailImage == nil ? 1.0 : 0.0)

            if let thumbnailImage {
                Image(decorative: thumbnailImage, scale: 1.0)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: width, height: height)
                    .clipped()
            }
        }
        .frame(width: width, height: height)
        .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(ColorTokens.borderPrimary, lineWidth: BorderTokens.hairlineBorder)
        }
    }

    private func trimHandle(isActive: Bool) -> some View {
        ZStack {
            Rectangle()
                .fill(ColorTokens.accentPrimary.opacity(isActive ? 0.50 : (showsHandles ? 0.25 : 0.0)))

            Capsule(style: .continuous)
                .fill(Color.white.opacity(showsHandles || isActive ? 0.90 : 0.0))
                .frame(width: 2, height: min(18, height * 0.42))
        }
    }
}
