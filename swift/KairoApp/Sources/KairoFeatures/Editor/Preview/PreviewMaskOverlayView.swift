import SwiftUI
import KairoDesignSystem
import KairoKit

/// Direct on-canvas overlay for repositioning and resizing the currently selected privacy mask.
public struct PreviewMaskOverlayView: View {
    private let model: EditorModel
    private let mask: KairoMask
    private let stageSize: CGSize

    @State private var dragStartRect: KairoRect?
    @State private var dragStartRecPoint: KairoVec2?

    public init(model: EditorModel, mask: KairoMask, stageSize: CGSize) {
        self.model = model
        self.mask = mask
        self.stageSize = stageSize
    }

    private enum Corner: CaseIterable {
        case topLeft, topRight, bottomLeft, bottomRight

        var cursor: KairoCursor {
            switch self {
            case .topLeft, .bottomRight: return .resizeNorthWestSouthEast
            case .topRight, .bottomLeft: return .resizeNorthEastSouthWest
            }
        }
    }

    public var body: some View {
        if let previewRect = model.recordingToPreview(mask.rect),
           stageSize.width > 1,
           stageSize.height > 1
        {
            let rect = CGRect(
                x: previewRect.x * stageSize.width,
                y: previewRect.y * stageSize.height,
                width: max(16, previewRect.w * stageSize.width),
                height: max(16, previewRect.h * stageSize.height)
            )
            let handleSize = LayoutTokens.Editor.cropHandleSize

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: RadiusTokens.xs, style: .continuous)
                    .fill(ColorTokens.trackMask.opacity(0.12))
                    .overlay {
                        RoundedRectangle(cornerRadius: RadiusTokens.xs, style: .continuous)
                            .strokeBorder(ColorTokens.trackMask, lineWidth: 1.5)
                    }
                    .frame(width: rect.width, height: rect.height)
                    .offset(x: rect.minX, y: rect.minY)
                    .kairoCursor(.openHand)
                    .gesture(
                        DragGesture(minimumDistance: 1, coordinateSpace: .named("previewStage"))
                            .onChanged { value in
                                moveMask(to: value.location, startedAt: value.startLocation)
                            }
                            .onEnded { _ in
                                dragStartRect = nil
                                dragStartRecPoint = nil
                            }
                    )

                ForEach(Corner.allCases, id: \.self) { corner in
                    let point = cornerPoint(for: corner, in: rect)
                    Circle()
                        .fill(Color.white)
                        .overlay {
                            Circle()
                                .strokeBorder(ColorTokens.trackMask, lineWidth: 1.5)
                        }
                        .frame(width: handleSize, height: handleSize)
                        .position(point)
                        .contentShape(.rect.inset(by: -SpacingTokens.xs))
                        .kairoCursor(corner.cursor)
                        .highPriorityGesture(
                            DragGesture(minimumDistance: 1, coordinateSpace: .named("previewStage"))
                                .onChanged { value in
                                    resizeMask(corner: corner, location: value.location)
                                }
                                .onEnded { _ in
                                    dragStartRect = nil
                                }
                        )
                }
            }
            .frame(width: stageSize.width, height: stageSize.height, alignment: .topLeading)
        }
    }

    private func cornerPoint(for corner: Corner, in rect: CGRect) -> CGPoint {
        switch corner {
        case .topLeft: return CGPoint(x: rect.minX, y: rect.minY)
        case .topRight: return CGPoint(x: rect.maxX, y: rect.minY)
        case .bottomLeft: return CGPoint(x: rect.minX, y: rect.maxY)
        case .bottomRight: return CGPoint(x: rect.maxX, y: rect.maxY)
        }
    }

    private func recordingPoint(for stageLocation: CGPoint) -> KairoVec2? {
        let nx = Double(stageLocation.x / max(1, stageSize.width))
        let ny = Double(stageLocation.y / max(1, stageSize.height))
        return model.previewToRecording(normX: nx, normY: ny)
    }

    private func moveMask(to location: CGPoint, startedAt startLocation: CGPoint) {
        if dragStartRect == nil {
            dragStartRect = mask.rect
            dragStartRecPoint = recordingPoint(for: startLocation)
        }
        guard let initial = dragStartRect,
              let startRec = dragStartRecPoint,
              let currentRec = recordingPoint(for: location)
        else { return }

        let dx = currentRec.x - startRec.x
        let dy = currentRec.y - startRec.y
        let moved = KairoRect(
            x: initial.x + dx,
            y: initial.y + dy,
            w: initial.w,
            h: initial.h
        ).clampedNormalized(minSize: 0.04)

        commitMaskRect(moved)
    }

    private func resizeMask(corner: Corner, location: CGPoint) {
        if dragStartRect == nil {
            dragStartRect = mask.rect
        }
        guard let initial = dragStartRect,
              let rec = recordingPoint(for: location)
        else { return }

        let minSize = 0.04
        var left = initial.x
        var top = initial.y
        var right = initial.maxX
        var bottom = initial.maxY

        switch corner {
        case .topLeft:
            left = min(max(rec.x, 0), right - minSize)
            top = min(max(rec.y, 0), bottom - minSize)
        case .topRight:
            right = max(min(rec.x, 1), left + minSize)
            top = min(max(rec.y, 0), bottom - minSize)
        case .bottomLeft:
            left = min(max(rec.x, 0), right - minSize)
            bottom = max(min(rec.y, 1), top + minSize)
        case .bottomRight:
            right = max(min(rec.x, 1), left + minSize)
            bottom = max(min(rec.y, 1), top + minSize)
        }

        let updated = KairoRect(x: left, y: top, w: right - left, h: bottom - top)
        commitMaskRect(updated)
    }

    private func commitMaskRect(_ rect: KairoRect) {
        let maskID = mask.id
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.masks.firstIndex(where: { $0.id == maskID }) else { return }
            draft.timeline.masks[idx].rect = rect
        }
    }
}
