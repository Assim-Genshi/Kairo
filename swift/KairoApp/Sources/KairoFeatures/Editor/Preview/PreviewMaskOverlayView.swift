import SwiftUI
import KairoDesignSystem
import KairoKit

/// Direct on-canvas overlay for repositioning and resizing the currently selected privacy mask.
/// Uses the shared `KairoSelectionBoxView` and tracks live zoomed/padded preview geometry at 60fps.
public struct PreviewMaskOverlayView: View {
    private let model: EditorModel
    private let mask: KairoMask
    private let stageSize: CGSize

    public init(model: EditorModel, mask: KairoMask, stageSize: CGSize) {
        self.model = model
        self.mask = mask
        self.stageSize = stageSize
    }

    public var body: some View {
        // Observe live editor geometry inputs so scrubbing, zooming, padding, aspect, and crop
        // immediately reposition the mask box without waiting for a stale cached frame.
        let _ = model.playheadMs
        let _ = model.renderRevision
        let _ = model.project.style
        let _ = mask.rect

        TimelineView(.animation(paused: !model.isPlaying)) { _ in
            if stageSize.width > 1,
               stageSize.height > 1,
               let previewRect = model.recordingToPreview(mask.rect)
            {
                let maskStageRect = stageRect(from: previewRect)
                let screenStageRect = model.recordingToPreview(model.project.style.crop)
                    .map { stageRect(from: $0) }
                let minWidth = max(
                    LayoutTokens.Picker.minAreaExtent,
                    (screenStageRect?.width ?? stageSize.width) * LayoutTokens.Editor.maskMinNormalizedExtent
                )
                let minHeight = max(
                    LayoutTokens.Picker.minAreaExtent,
                    (screenStageRect?.height ?? stageSize.height) * LayoutTokens.Editor.maskMinNormalizedExtent
                )

                KairoSelectionBoxView(
                    rect: maskStageRect,
                    bounds: stageSize,
                    constraintRect: screenStageRect,
                    minSize: CGSize(width: minWidth, height: minHeight),
                    allowsNewSelection: false,
                    showsDimBackdrop: false,
                    borderColor: ColorTokens.trackMask,
                    handleAccentColor: ColorTokens.trackMask,
                    fillColor: ColorTokens.trackMask.opacity(0.12),
                    cornerRadius: RadiusTokens.xs,
                    onChange: { updatedStageRect in
                        commitStageRect(updatedStageRect)
                    }
                )
                .clipShape(
                    RoundedRectangle(cornerRadius: RadiusTokens.sm, style: .continuous)
                        .inset(by: -LayoutTokens.Picker.cornerHandleSize)
                )
            }
        }
    }

    private func stageRect(from normalized: KairoRect) -> CGRect {
        CGRect(
            x: normalized.x * stageSize.width,
            y: normalized.y * stageSize.height,
            width: normalized.w * stageSize.width,
            height: normalized.h * stageSize.height
        )
    }

    private func commitStageRect(_ stageRect: CGRect) {
        guard stageSize.width > 1, stageSize.height > 1 else { return }
        let topLeft = model.previewToRecording(
            normX: Double(stageRect.minX / stageSize.width),
            normY: Double(stageRect.minY / stageSize.height)
        )
        let bottomRight = model.previewToRecording(
            normX: Double(stageRect.maxX / stageSize.width),
            normY: Double(stageRect.maxY / stageSize.height)
        )
        guard let topLeft, let bottomRight else { return }

        let minExtent = LayoutTokens.Editor.maskMinNormalizedExtent
        let left = min(topLeft.x, bottomRight.x)
        let top = min(topLeft.y, bottomRight.y)
        let width = abs(bottomRight.x - topLeft.x)
        let height = abs(bottomRight.y - topLeft.y)
        let normalized = KairoRect(x: left, y: top, w: width, h: height)
            .clampedNormalized(minSize: minExtent)

        let maskID = mask.id
        model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.masks.firstIndex(where: { $0.id == maskID }) else { return }
            draft.timeline.masks[idx].rect = normalized
        }
    }
}
