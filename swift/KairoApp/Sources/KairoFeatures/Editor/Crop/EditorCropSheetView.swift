import AppKit
import AVFoundation
import SwiftUI
import KairoDesignSystem
import KairoKit

/// Modal sheet for cropping the uncropped source screen recording using the shared `KairoSelectionBoxView`.
public struct EditorCropSheetView: View {
    private let model: EditorModel
    @Environment(\.dismiss) private var dismiss

    @State private var draftCrop: KairoRect
    @State private var sourceFrame: NSImage?
    @State private var isLoadingFrame: Bool = true

    public init(model: EditorModel) {
        self.model = model
        _draftCrop = State(initialValue: model.project.style.crop)
    }

    private var sourcePixelSize: CGSize {
        let meta = model.recording.meta.screen
        if meta.width > 0, meta.height > 0 {
            return CGSize(width: CGFloat(meta.width), height: CGFloat(meta.height))
        }
        if let frame = sourceFrame, frame.size.width > 0, frame.size.height > 0 {
            return frame.size
        }
        return CGSize(width: 1920, height: 1080)
    }

    private var sourceAspectRatio: CGFloat {
        let size = sourcePixelSize
        return max(0.2, min(5.0, size.width / max(1, size.height)))
    }

    private var cropDimensionsSummary: String {
        let src = sourcePixelSize
        let croppedW = max(1, Int((draftCrop.w * src.width).rounded()))
        let croppedH = max(1, Int((draftCrop.h * src.height).rounded()))
        let srcW = max(1, Int(src.width.rounded()))
        let srcH = max(1, Int(src.height.rounded()))
        if draftCrop.isFullUnit {
            return "\(srcW) × \(srcH) px · Full recording"
        }
        return "\(croppedW) × \(croppedH) px · Source \(srcW) × \(srcH)"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            header
            cropCanvas
            footer
        }
        .padding(SpacingTokens.lg)
        .frame(width: LayoutTokens.Editor.cropSheetWidth)
        .background(ColorTokens.primary)
        .task {
            await loadUncroppedSourceFrame()
        }
        .onExitCommand {
            dismiss()
        }
        .overlay {
            KairoTooltipHostView()
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
                Text("Crop Recording")
                    .font(TypographyTokens.windowTitle)
                    .foregroundStyle(ColorTokens.contentPrimary)
                Text(cropDimensionsSummary)
                    .font(TypographyTokens.caption)
                    .foregroundStyle(ColorTokens.contentDimmed)
            }

            Spacer()

            KairoButton(icon: .x, accessibilityLabel: "Close Crop", variant: .secondary, size: .compact) {
                dismiss()
            }
        }
    }

    private var cropCanvas: some View {
        GeometryReader { proxy in
            let inset = SpacingTokens.md
            let available = CGSize(
                width: max(80, proxy.size.width - inset * 2),
                height: max(80, proxy.size.height - inset * 2)
            )
            let fitted = fittedSize(in: available, aspect: sourceAspectRatio)
            let fittedOrigin = CGPoint(
                x: (proxy.size.width - fitted.width) * 0.5,
                y: (proxy.size.height - fitted.height) * 0.5
            )
            let fittedRect = CGRect(origin: fittedOrigin, size: fitted)
            let cropCanvasRect = CGRect(
                x: fittedRect.minX + draftCrop.x * fittedRect.width,
                y: fittedRect.minY + draftCrop.y * fittedRect.height,
                width: draftCrop.w * fittedRect.width,
                height: draftCrop.h * fittedRect.height
            )
            let minWidth = max(
                LayoutTokens.Picker.minAreaExtent,
                fittedRect.width * LayoutTokens.Editor.cropMinNormalizedExtent
            )
            let minHeight = max(
                LayoutTokens.Picker.minAreaExtent,
                fittedRect.height * LayoutTokens.Editor.cropMinNormalizedExtent
            )

            ZStack(alignment: .topLeading) {
                ZStack {
                    if let sourceFrame {
                        Image(nsImage: sourceFrame)
                            .resizable()
                            .interpolation(.high)
                            .frame(width: fittedRect.width, height: fittedRect.height)
                    } else {
                        ColorTokens.editorStageBackground
                            .frame(width: fittedRect.width, height: fittedRect.height)
                            .overlay {
                                if isLoadingFrame {
                                    ProgressView()
                                        .controlSize(.small)
                                }
                            }
                    }
                }
                .frame(width: fittedRect.width, height: fittedRect.height)
                .clipShape(.rect(cornerRadius: RadiusTokens.xs, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: RadiusTokens.xs, style: .continuous)
                        .strokeBorder(ColorTokens.borderPrimary, lineWidth: BorderTokens.hairlineBorder)
                }
                .position(x: fittedRect.midX, y: fittedRect.midY)

                KairoSelectionBoxView(
                    rect: cropCanvasRect,
                    bounds: proxy.size,
                    constraintRect: fittedRect,
                    minSize: CGSize(width: minWidth, height: minHeight),
                    allowsNewSelection: true,
                    showsDimBackdrop: true,
                    borderColor: ColorTokens.pickerSelectionBorder,
                    handleAccentColor: ColorTokens.accentPrimary,
                    fillColor: .clear,
                    cornerRadius: RadiusTokens.xs,
                    onChange: { updatedRect in
                        updateDraftCrop(from: updatedRect, in: fittedRect)
                    }
                )
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
        }
        .frame(height: LayoutTokens.Editor.cropCanvasHeight)
        .background(ColorTokens.secondary)
        .clipShape(.rect(cornerRadius: RadiusTokens.md, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: RadiusTokens.md, style: .continuous)
                .strokeBorder(ColorTokens.borderPrimary, lineWidth: BorderTokens.hairlineBorder)
        }
    }

    private var footer: some View {
        HStack(spacing: SpacingTokens.sm) {
            KairoButton("Reset", variant: .secondary, size: .compact) {
                draftCrop = .unit
            }
            .disabled(draftCrop.isFullUnit)

            Text("Drag corners to resize, drag inside to move, or drag outside to draw a new crop.")
                .font(TypographyTokens.caption)
                .foregroundStyle(ColorTokens.contentDimmed)
                .lineLimit(1)

            Spacer()

            KairoButton("Cancel", variant: .secondary, size: .compact) {
                dismiss()
            }

            KairoButton("Apply Crop", icon: .check, variant: .primary, size: .compact) {
                applyCrop()
            }
        }
    }

    private func updateDraftCrop(from canvasRect: CGRect, in fittedRect: CGRect) {
        guard fittedRect.width > 1, fittedRect.height > 1 else { return }
        let normalized = KairoRect(
            x: Double((canvasRect.minX - fittedRect.minX) / fittedRect.width),
            y: Double((canvasRect.minY - fittedRect.minY) / fittedRect.height),
            w: Double(canvasRect.width / fittedRect.width),
            h: Double(canvasRect.height / fittedRect.height)
        ).clampedNormalized(minSize: LayoutTokens.Editor.cropMinNormalizedExtent)
        draftCrop = normalized
    }

    private func applyCrop() {
        model.mutateProject(coalesce: false, rebuildAudio: false) { draft in
            draft.style.crop = draftCrop
        }
        dismiss()
    }

    private func loadUncroppedSourceFrame() async {
        let screenFile = model.recording.meta.screen.file.isEmpty ? "screen.mov" : model.recording.meta.screen.file
        let videoURL = URL(fileURLWithPath: model.packagePath, isDirectory: true)
            .appendingPathComponent("recording", isDirectory: true)
            .appendingPathComponent(screenFile)
        let offsetMs = model.recording.meta.screen.offsetMs
        let currentSourceMs = resolvedSourceMs()
        let maxDim = LayoutTokens.Editor.cropPreviewFrameMaxDimension

        let decoded: NSImage? = await Task.detached(priority: .userInitiated) {
            guard FileManager.default.fileExists(atPath: videoURL.path) else { return nil }
            let asset = AVURLAsset(url: videoURL)
            let generator = AVAssetImageGenerator(asset: asset)
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: maxDim, height: maxDim)
            let tolerance = CMTime(seconds: 0.15, preferredTimescale: 600)
            generator.requestedTimeToleranceBefore = tolerance
            generator.requestedTimeToleranceAfter = tolerance

            let targetSeconds = max(0, (currentSourceMs - offsetMs) / 1000.0)
            let targetTime = CMTime(seconds: targetSeconds, preferredTimescale: 600)

            if let (cgImage, _) = try? await generator.image(at: targetTime) {
                return NSImage(
                    cgImage: cgImage,
                    size: NSSize(width: cgImage.width, height: cgImage.height)
                )
            }
            if let (cgImage, _) = try? await generator.image(at: .zero) {
                return NSImage(
                    cgImage: cgImage,
                    size: NSSize(width: cgImage.width, height: cgImage.height)
                )
            }
            return nil
        }.value

        if let decoded {
            sourceFrame = decoded
        } else if let fallback = model.previewThumbnail {
            sourceFrame = fallback
        }
        isLoadingFrame = false
    }

    private func resolvedSourceMs() -> Double {
        let playbackMs = model.livePlayheadMs()
        for link in model.timeMapLinks {
            if playbackMs >= link.pbStart && playbackMs <= link.pbEnd {
                return link.srcStart + (playbackMs - link.pbStart) * max(link.speed, 0.05)
            }
            if playbackMs < link.pbStart {
                return link.srcStart
            }
        }
        return max(0, min(playbackMs, model.sourceDurationMs))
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
