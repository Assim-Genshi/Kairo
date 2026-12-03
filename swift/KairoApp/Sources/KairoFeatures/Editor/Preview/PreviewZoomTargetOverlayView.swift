import SwiftUI
import KairoDesignSystem
import KairoKit

/// Interactive crosshair overlay allowing users to click or drag on the video canvas
/// to aim the selected Manual Zoom target directly.
public struct PreviewZoomTargetOverlayView: View {
    private let model: EditorModel
    private let zoom: KairoZoom
    private let stageSize: CGSize

    public init(model: EditorModel, zoom: KairoZoom, stageSize: CGSize) {
        self.model = model
        self.zoom = zoom
        self.stageSize = stageSize
    }

    private var manualTarget: KairoVec2? {
        if case .manual(let target) = zoom.mode {
            return target
        }
        return nil
    }

    public var body: some View {
        ZStack(alignment: .topLeading) {
            Color.white.opacity(0.001)
                .contentShape(.rect)
                .kairoCursor(.crosshair)
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .named("previewStage"))
                        .onChanged { value in
                            let nx = min(max(Double(value.location.x / max(1, stageSize.width)), 0), 1)
                            let ny = min(max(Double(value.location.y / max(1, stageSize.height)), 0), 1)
                            model.pickZoomTarget(zoomID: zoom.id, normX: nx, normY: ny)
                        }
                )

            if let target = manualTarget,
               let screenRect = model.recordingToPreview(model.project.style.crop)
            {
                let px = (screenRect.x + target.x * screenRect.w) * stageSize.width
                let py = (screenRect.y + target.y * screenRect.h) * stageSize.height

                ZStack {
                    Circle()
                        .strokeBorder(ColorTokens.trackZoom, lineWidth: 2)
                        .background(Circle().fill(ColorTokens.trackZoom.opacity(0.20)))
                        .frame(width: 28, height: 28)

                    KairoIconView(.crosshair, size: 16)
                        .foregroundStyle(Color.white)
                }
                .shadow(color: ColorTokens.shadowControl, radius: 4, y: 1)
                .position(x: px, y: py)
                .allowsHitTesting(false)
            }
        }
        .frame(width: stageSize.width, height: stageSize.height)
    }
}
