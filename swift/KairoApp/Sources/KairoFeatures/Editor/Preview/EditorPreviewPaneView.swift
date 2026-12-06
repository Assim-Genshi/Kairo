import SwiftUI
import KairoDesignSystem
import KairoKit

/// Top-Right zone of the Editor workspace: aspect-fitted zero-copy 60fps Metal preview canvas
/// with direct Mask, Manual Zoom target, and Crop overlays plus floating status / quick-export pills.
public struct EditorPreviewPaneView: View {
    private let model: EditorModel

    public init(model: EditorModel) {
        self.model = model
    }

    public var body: some View {
        ZStack {
            GeometryReader { proxy in
                let available = CGSize(
                    width: max(60, proxy.size.width - SpacingTokens.xl * 2),
                    height: max(60, proxy.size.height - SpacingTokens.xl * 2)
                )
                let fitted = fittedSize(in: available, aspect: model.outputAspectRatio)

                ZStack {
                    ZStack {
                        if model.surfaceId != 0 {
                            KairoMetalView(
                                source: .editor(surfaceId: model.surfaceId, playbackMs: model.playheadMs),
                                isPlaying: model.isPlaying,
                                revision: model.renderRevision,
                                playheadProvider: { [weak model] in
                                    model?.livePlayheadMs() ?? 0
                                },
                                onFirstFrameRendered: { [weak model] in
                                    model?.markLivePreviewRendered()
                                }
                            )
                            .frame(width: fitted.width, height: fitted.height)
                        } else {
                            ColorTokens.editorStageBackground
                                .frame(width: fitted.width, height: fitted.height)
                        }

                        if !model.hasRenderedLivePreview, let thumbnail = model.previewThumbnail {
                            Image(nsImage: thumbnail)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: fitted.width, height: fitted.height)
                                .allowsHitTesting(false)
                        }
                    }
                    .frame(width: fitted.width, height: fitted.height)
                    .clipShape(.rect(cornerRadius: RadiusTokens.sm, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: RadiusTokens.sm, style: .continuous)
                            .strokeBorder(ColorTokens.borderPrimary, lineWidth: BorderTokens.hairlineBorder)
                    }
                    .shadow(
                        color: ColorTokens.shadowToolbar,
                        radius: ShadowTokens.toolbarBlur,
                        y: ShadowTokens.toolbarOffsetY
                    )

                    if model.isCropMode {
                        PreviewCropOverlayView(model: model, stageSize: fitted)
                    } else if let selectedMask = model.selectedMask {
                        PreviewMaskOverlayView(model: model, mask: selectedMask, stageSize: fitted)
                    } else if let selectedZoom = model.selectedZoom, selectedZoom.mode.kind == .manual {
                        PreviewZoomTargetOverlayView(model: model, zoom: selectedZoom, stageSize: fitted)
                    }
                }
                .coordinateSpace(name: "previewStage")
                .frame(width: fitted.width, height: fitted.height)
                .position(x: proxy.size.width * 0.5, y: proxy.size.height * 0.5)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .top) {
            if let message = model.statusMessage ?? (model.isLoadingProject ? "Loading project…" : nil) {
                KairoHintPill(message, icon: .sparkles, tone: .neutral)
                    .padding(.top, SpacingTokens.md)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .overlay(alignment: .topTrailing) {
            if model.isFreshRecording && !model.exportState.isExporting {
                KairoHintPill(
                    "Fresh recording ready",
                    icon: .sparkles,
                    tone: .accent,
                    action: KairoHintPillAction(title: "Export & Copy") {
                        model.quickExportAndCopy()
                    }
                )
                .padding(SpacingTokens.md)
            }
        }
        .overlay(alignment: .bottomLeading) {
            if let selectedZoom = model.selectedZoom, selectedZoom.mode.kind == .manual {
                KairoHintPill(
                    "Click or drag on the video to set the zoom target",
                    icon: .crosshair,
                    tone: .neutral
                )
                .padding(SpacingTokens.md)
            }
        }
    }

    private func fittedSize(in available: CGSize, aspect: CGFloat) -> CGSize {
        let safeAspect = max(0.2, min(5.0, aspect))
        let widthByHeight = available.height * safeAspect
        if widthByHeight <= available.width {
            return CGSize(width: widthByHeight, height: available.height)
        }
        return CGSize(width: available.width, height: available.width / safeAspect)
    }
}
