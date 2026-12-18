import SwiftUI
import KairoDesignSystem

/// Per-display drag-to-select, move, and corner-resize overlay for recording a custom area.
public struct AreaPickerOverlayView: View {
    public let displayID: UInt32
    @Bindable public var model: AreaSelectionModel
    public let onConfirm: (AreaSelection) -> Void
    public let onCancel: () -> Void

    static let coordinateSpaceName = "AreaPickerOverlay"

    @State private var actionBarFrame: CGRect = .zero

    public init(
        displayID: UInt32,
        model: AreaSelectionModel,
        onConfirm: @escaping (AreaSelection) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.displayID = displayID
        self.model = model
        self.onConfirm = onConfirm
        self.onCancel = onCancel
    }

    public var body: some View {
        GeometryReader { proxy in
            let bounds = proxy.size
            let selection = model.rect(on: displayID)
            let selectionRadius: CGFloat = selection.map {
                min(LayoutTokens.Picker.areaSelectionCornerRadius, min($0.width, $0.height) * 0.5)
            } ?? 0

            ZStack(alignment: .topLeading) {
                DimCutoutShape(cutout: selection, cornerRadius: selectionRadius)
                    .fill(ColorTokens.pickerDim, style: FillStyle(eoFill: true))

                if let selection, selection.width > 0, selection.height > 0 {
                    RoundedRectangle(cornerRadius: selectionRadius, style: .continuous)
                        .strokeBorder(
                            ColorTokens.pickerSelectionBorder,
                            lineWidth: LayoutTokens.Picker.selectionStrokeWidth
                        )
                        .frame(width: selection.width, height: selection.height)
                        .position(x: selection.midX, y: selection.midY)
                        .allowsHitTesting(false)

                    ForEach(AreaCorner.allCases, id: \.self) { corner in
                        AreaCornerHandle(corner: corner, position: corner.point(in: selection))
                    }

                    AreaSelectionDimensionsBadge(selection: selection, bounds: bounds)
                }

                VStack {
                    KairoHintPill(
                        "Drag to select an area · Return to confirm · Esc to cancel",
                        icon: .crop
                    )
                    .padding(.top, LayoutTokens.Picker.hintTopOffset)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .allowsHitTesting(false)

                if let selection, !model.isDragging, let confirmed = model.confirmedSelection() {
                    AreaSelectionActionBar(
                        selection: selection,
                        bounds: bounds,
                        confirmTitle: model.recordAfterConfirm ? "Record" : "Use Area",
                        onCancel: onCancel,
                        onConfirm: { onConfirm(confirmed) },
                        onFrameChange: { actionBarFrame = $0 }
                    )
                }
            }
            .coordinateSpace(.named(Self.coordinateSpaceName))
            .frame(width: bounds.width, height: bounds.height)
            .background {
                KairoCursorTracker { point in cursor(at: point) }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { value in
                        if !model.isDragging {
                            model.beginDrag(at: value.startLocation, onDisplay: displayID, in: bounds)
                        }
                        model.updateDrag(to: value.location, onDisplay: displayID, in: bounds)
                    }
                    .onEnded { _ in
                        model.endDrag()
                    }
            )
        }
        .onExitCommand(perform: onCancel)
        .accessibilityLabel("Area Picker")
    }

    /// Pointer for the current drag state, or — when idle — for what lies under `point`.
    private func cursor(at point: CGPoint) -> KairoCursor? {
        let selection = model.rect(on: displayID)

        if let dragMode = model.dragMode, model.activeDisplayID == displayID {
            switch dragMode {
            case .new: return .crosshair
            case .move: return .closedHand
            case .resize(let anchor):
                let isDiagonalNWSE = (point.x - anchor.x) * (point.y - anchor.y) >= 0
                return isDiagonalNWSE ? .resizeNorthWestSouthEast : .resizeNorthEastSouthWest
            }
        }

        guard let selection, selection.width > 0, selection.height > 0 else { return .crosshair }

        if model.confirmedSelection() != nil, actionBarFrame.contains(point) {
            return .arrow
        }
        if let corner = AreaSelectionModel.corner(near: point, in: selection) {
            switch corner {
            case .topLeft, .bottomRight: return .resizeNorthWestSouthEast
            case .topRight, .bottomLeft: return .resizeNorthEastSouthWest
            }
        }
        return selection.contains(point) ? .openHand : .crosshair
    }
}
