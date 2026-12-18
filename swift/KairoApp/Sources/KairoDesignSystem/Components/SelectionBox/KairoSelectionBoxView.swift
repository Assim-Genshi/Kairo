import SwiftUI

/// Reusable interactive rectangular selection box with single-gesture move, corner-resize,
/// optional draw-new-selection, dimmed cutout backdrop, and live hover/drag cursor tracking.
/// Powered by `KairoSelectionHandleView` so handle styling stays unified across the app.
public struct KairoSelectionBoxView: View {
    public let rect: CGRect?
    public let bounds: CGSize
    public let constraintRect: CGRect?
    public let minSize: CGSize
    public let allowsNewSelection: Bool
    public let showsDimBackdrop: Bool
    public let borderColor: Color
    public let handleAccentColor: Color
    public let fillColor: Color
    public let cornerRadius: CGFloat
    public let onChange: (CGRect) -> Void
    public let onDragStateChange: ((Bool) -> Void)?

    private enum DragMode: Equatable {
        case new(anchor: CGPoint)
        case move(offset: CGSize, originalSize: CGSize)
        case resize(corner: KairoSelectionHandleCorner, oppositeAnchor: CGPoint)
        case ignored
    }

    @State private var dragMode: DragMode?
    @State private var liveNewRect: CGRect?

    public init(
        rect: CGRect?,
        bounds: CGSize,
        constraintRect: CGRect? = nil,
        minSize: CGSize = CGSize(
            width: LayoutTokens.Picker.minAreaExtent,
            height: LayoutTokens.Picker.minAreaExtent
        ),
        allowsNewSelection: Bool = false,
        showsDimBackdrop: Bool = false,
        borderColor: Color = ColorTokens.pickerSelectionBorder,
        handleAccentColor: Color = ColorTokens.accentPrimary,
        fillColor: Color = .clear,
        cornerRadius: CGFloat = 0,
        onChange: @escaping (CGRect) -> Void,
        onDragStateChange: ((Bool) -> Void)? = nil
    ) {
        self.rect = rect
        self.bounds = bounds
        self.constraintRect = constraintRect
        self.minSize = minSize
        self.allowsNewSelection = allowsNewSelection
        self.showsDimBackdrop = showsDimBackdrop
        self.borderColor = borderColor
        self.handleAccentColor = handleAccentColor
        self.fillColor = fillColor
        self.cornerRadius = cornerRadius
        self.onChange = onChange
        self.onDragStateChange = onDragStateChange
    }

    private var effectiveConstraint: CGRect {
        let stage = CGRect(origin: .zero, size: bounds)
        guard let constraintRect, constraintRect.width > 0, constraintRect.height > 0 else {
            return stage
        }
        return constraintRect
    }

    private var displayedRect: CGRect? {
        liveNewRect ?? rect
    }

    public var body: some View {
        let activeRect = displayedRect

        ZStack(alignment: .topLeading) {
            if showsDimBackdrop {
                KairoDimCutoutShape(cutout: activeRect, cornerRadius: cornerRadius)
                    .fill(ColorTokens.pickerDim, style: FillStyle(eoFill: true))
                    .allowsHitTesting(false)
            }

            if let activeRect, activeRect.width > 0, activeRect.height > 0 {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(fillColor)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(borderColor, lineWidth: LayoutTokens.Picker.selectionStrokeWidth)
                    }
                    .frame(width: activeRect.width, height: activeRect.height)
                    .position(x: activeRect.midX, y: activeRect.midY)
                    .allowsHitTesting(false)

                ForEach(KairoSelectionHandleCorner.allCases, id: \.self) { corner in
                    KairoSelectionHandleView(
                        corner: corner,
                        position: corner.point(in: activeRect),
                        accentColor: handleAccentColor
                    )
                }
            }
        }
        .frame(width: bounds.width, height: bounds.height, alignment: .topLeading)
        .background {
            KairoCursorTracker { point in cursor(at: point) }
        }
        .contentShape(.rect)
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .onChanged { value in
                    if dragMode == nil {
                        beginDrag(at: value.startLocation)
                    }
                    updateDrag(to: value.location)
                }
                .onEnded { _ in
                    endDrag()
                }
        )
    }

    private func beginDrag(at point: CGPoint) {
        let constraint = effectiveConstraint
        if let current = rect, current.width > 0, current.height > 0 {
            if let hitCorner = KairoSelectionHandleCorner.near(point, in: current) {
                dragMode = .resize(
                    corner: hitCorner,
                    oppositeAnchor: hitCorner.oppositePoint(in: current)
                )
                onDragStateChange?(true)
                return
            }
            if current.contains(point) {
                dragMode = .move(
                    offset: CGSize(width: point.x - current.minX, height: point.y - current.minY),
                    originalSize: current.size
                )
                onDragStateChange?(true)
                return
            }
        }

        if allowsNewSelection {
            let clamped = clamp(point, to: constraint)
            dragMode = .new(anchor: clamped)
            liveNewRect = CGRect(origin: clamped, size: .zero)
            onDragStateChange?(true)
        } else {
            dragMode = .ignored
        }
    }

    private func updateDrag(to point: CGPoint) {
        guard let dragMode else { return }
        let constraint = effectiveConstraint
        let clamped = clamp(point, to: constraint)
        let minW = min(max(1, minSize.width), max(1, constraint.width))
        let minH = min(max(1, minSize.height), max(1, constraint.height))

        switch dragMode {
        case .ignored:
            return

        case .move(let offset, let originalSize):
            let width = min(originalSize.width, constraint.width)
            let height = min(originalSize.height, constraint.height)
            let maxX = max(constraint.minX, constraint.maxX - width)
            let maxY = max(constraint.minY, constraint.maxY - height)
            let originX = min(max(constraint.minX, clamped.x - offset.width), maxX)
            let originY = min(max(constraint.minY, clamped.y - offset.height), maxY)
            onChange(CGRect(x: originX, y: originY, width: width, height: height))

        case .resize(let corner, let anchor):
            var left: CGFloat
            var right: CGFloat
            var top: CGFloat
            var bottom: CGFloat

            switch corner {
            case .topLeft:
                left = min(clamped.x, anchor.x - minW)
                right = anchor.x
                top = min(clamped.y, anchor.y - minH)
                bottom = anchor.y
            case .topRight:
                left = anchor.x
                right = max(clamped.x, anchor.x + minW)
                top = min(clamped.y, anchor.y - minH)
                bottom = anchor.y
            case .bottomLeft:
                left = min(clamped.x, anchor.x - minW)
                right = anchor.x
                top = anchor.y
                bottom = max(clamped.y, anchor.y + minH)
            case .bottomRight:
                left = anchor.x
                right = max(clamped.x, anchor.x + minW)
                top = anchor.y
                bottom = max(clamped.y, anchor.y + minH)
            }

            left = max(constraint.minX, min(left, constraint.maxX - minW))
            right = min(constraint.maxX, max(right, left + minW))
            top = max(constraint.minY, min(top, constraint.maxY - minH))
            bottom = min(constraint.maxY, max(bottom, top + minH))

            onChange(CGRect(x: left, y: top, width: right - left, height: bottom - top))

        case .new(let anchor):
            let candidate = CGRect(
                x: min(anchor.x, clamped.x),
                y: min(anchor.y, clamped.y),
                width: abs(clamped.x - anchor.x),
                height: abs(clamped.y - anchor.y)
            )
            liveNewRect = candidate
            if candidate.width >= minW && candidate.height >= minH {
                onChange(candidate)
            }
        }
    }

    private func endDrag() {
        let wasActive = dragMode != nil && dragMode != .ignored
        dragMode = nil
        liveNewRect = nil
        if wasActive {
            onDragStateChange?(false)
        }
    }

    private func cursor(at point: CGPoint) -> KairoCursor? {
        if let dragMode {
            switch dragMode {
            case .new: return .crosshair
            case .move: return .closedHand
            case .resize(let corner, _): return corner.cursor
            case .ignored: return nil
            }
        }

        if let current = displayedRect, current.width > 0, current.height > 0 {
            if let corner = KairoSelectionHandleCorner.near(point, in: current) {
                return corner.cursor
            }
            if current.contains(point) {
                return .openHand
            }
        }
        return allowsNewSelection ? .crosshair : nil
    }

    private func clamp(_ point: CGPoint, to rect: CGRect) -> CGPoint {
        CGPoint(
            x: min(max(rect.minX, point.x), rect.maxX),
            y: min(max(rect.minY, point.y), rect.maxY)
        )
    }
}
