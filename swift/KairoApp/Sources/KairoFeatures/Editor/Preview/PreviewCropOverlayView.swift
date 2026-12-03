import SwiftUI
import KairoDesignSystem
import KairoKit

/// Interactive visual crop overlay allowing drag-to-adjust screen cropping directly on the preview stage.
public struct PreviewCropOverlayView: View {
    private let model: EditorModel
    private let stageSize: CGSize

    @State private var dragStartCrop: KairoRect?

    public init(model: EditorModel, stageSize: CGSize) {
        self.model = model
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
        let crop = model.project.style.crop
        let rect = CGRect(
            x: crop.x * stageSize.width,
            y: crop.y * stageSize.height,
            width: max(20, crop.w * stageSize.width),
            height: max(20, crop.h * stageSize.height)
        )
        let handleSize = LayoutTokens.Editor.cropHandleSize

        ZStack(alignment: .topLeading) {
            DimCutoutShape(cutout: rect, cornerRadius: RadiusTokens.xs)
                .fill(ColorTokens.pickerDim, style: FillStyle(eoFill: true))
                .allowsHitTesting(false)

            RoundedRectangle(cornerRadius: RadiusTokens.xs, style: .continuous)
                .strokeBorder(ColorTokens.accentPrimary, lineWidth: 2)
                .frame(width: rect.width, height: rect.height)
                .offset(x: rect.minX, y: rect.minY)
                .contentShape(.rect)
                .kairoCursor(.openHand)
                .gesture(
                    DragGesture(minimumDistance: 1, coordinateSpace: .named("previewStage"))
                        .onChanged { value in
                            if dragStartCrop == nil {
                                dragStartCrop = model.project.style.crop
                            }
                            guard let initial = dragStartCrop else { return }
                            let dx = Double(value.translation.width / max(1, stageSize.width))
                            let dy = Double(value.translation.height / max(1, stageSize.height))
                            let moved = KairoRect(
                                x: initial.x + dx,
                                y: initial.y + dy,
                                w: initial.w,
                                h: initial.h
                            ).clampedNormalized(minSize: 0.10)
                            commitCrop(moved)
                        }
                        .onEnded { _ in
                            dragStartCrop = nil
                        }
                )

            ForEach(Corner.allCases, id: \.self) { corner in
                let pt = cornerPoint(for: corner, in: rect)
                Circle()
                    .fill(Color.white)
                    .overlay {
                        Circle()
                            .strokeBorder(ColorTokens.accentPrimary, lineWidth: 1.5)
                    }
                    .frame(width: handleSize, height: handleSize)
                    .position(pt)
                    .contentShape(.rect.inset(by: -SpacingTokens.xs))
                    .kairoCursor(corner.cursor)
                    .highPriorityGesture(
                        DragGesture(minimumDistance: 1, coordinateSpace: .named("previewStage"))
                            .onChanged { value in
                                resizeCrop(corner: corner, location: value.location)
                            }
                            .onEnded { _ in
                                dragStartCrop = nil
                            }
                    )
            }
        }
        .frame(width: stageSize.width, height: stageSize.height, alignment: .topLeading)
        .overlay(alignment: .bottom) {
            HStack(spacing: SpacingTokens.sm) {
                KairoButton("Reset Crop", variant: .secondary, size: .compact) {
                    commitCrop(.unit)
                }
                KairoButton("Done Cropping", icon: .check, variant: .primary, size: .compact) {
                    model.isCropMode = false
                }
            }
            .padding(SpacingTokens.md)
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

    private func resizeCrop(corner: Corner, location: CGPoint) {
        if dragStartCrop == nil {
            dragStartCrop = model.project.style.crop
        }
        guard let initial = dragStartCrop else { return }

        let nx = min(max(Double(location.x / max(1, stageSize.width)), 0), 1)
        let ny = min(max(Double(location.y / max(1, stageSize.height)), 0), 1)
        let minSize = 0.10

        var left = initial.x
        var top = initial.y
        var right = initial.maxX
        var bottom = initial.maxY

        switch corner {
        case .topLeft:
            left = min(nx, right - minSize)
            top = min(ny, bottom - minSize)
        case .topRight:
            right = max(nx, left + minSize)
            top = min(ny, bottom - minSize)
        case .bottomLeft:
            left = min(nx, right - minSize)
            bottom = max(ny, top + minSize)
        case .bottomRight:
            right = max(nx, left + minSize)
            bottom = max(ny, top + minSize)
        }

        commitCrop(KairoRect(x: left, y: top, w: right - left, h: bottom - top))
    }

    private func commitCrop(_ rect: KairoRect) {
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            draft.style.crop = rect
        }
    }
}
