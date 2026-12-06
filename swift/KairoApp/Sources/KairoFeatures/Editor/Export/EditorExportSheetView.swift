import AppKit
import SwiftUI
import UniformTypeIdentifiers
import KairoDesignSystem
import KairoKit

/// Modal export sheet exposing all MP4/GIF settings, live Rust size/dimension estimates,
/// hardware encoder notices, export progress with ETA, and Finder/Clipboard finish actions.
public struct EditorExportSheetView: View {
    private let model: EditorModel
    @Environment(\.dismiss) private var dismiss

    @State private var draft: KairoExportSettings
    @State private var fitToSizeEnabled: Bool
    @State private var targetMbValue: Double

    public init(model: EditorModel) {
        self.model = model
        let current = model.project.export
        _draft = State(initialValue: current)
        _fitToSizeEnabled = State(initialValue: current.targetMb != nil)
        _targetMbValue = State(initialValue: Double(current.targetMb ?? 10))
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            header

            switch model.exportState {
            case .exporting(let progress, _, _):
                exportingView(progress: progress)
            case .succeeded(let stats):
                completedView(stats: stats)
            case .failed(let message):
                failedView(message: message)
            case .idle:
                settingsForm
            }
        }
        .padding(SpacingTokens.lg)
        .frame(width: LayoutTokens.Editor.exportSheetWidth)
        .background(ColorTokens.primary)
        .onAppear {
            if case .failed = model.exportState {
                model.dismissExportResult()
            }
            model.refreshExportEstimate(for: draft)
        }
        .onDisappear {
            if case .failed = model.exportState {
                model.dismissExportResult()
            }
        }
        .onChange(of: draft) { _, next in
            model.refreshExportEstimate(for: next)
        }
        .overlay {
            KairoTooltipHostView()
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
                Text("Export Video")
                    .font(TypographyTokens.windowTitle)
                    .foregroundStyle(ColorTokens.contentPrimary)
                Text(model.windowTitle)
                    .font(TypographyTokens.caption)
                    .foregroundStyle(ColorTokens.contentDimmed)
            }

            Spacer()

            KairoButton(icon: .x, accessibilityLabel: "Close Export", variant: .secondary, size: .compact) {
                dismiss()
            }
        }
    }

    private var settingsForm: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            KairoSegmentedTabs(
                selection: Binding(
                    get: { draft.format },
                    set: { newFormat in
                        draft.format = newFormat
                        if newFormat == .gif {
                            if !KairoExportSettings.gifHeights.contains(draft.height) {
                                draft.height = 480
                            }
                            if !KairoExportSettings.gifFps.contains(draft.fps) {
                                draft.fps = 15
                            }
                            fitToSizeEnabled = false
                            draft.targetMb = nil
                        } else {
                            if !KairoExportSettings.mp4Heights.contains(draft.height) {
                                draft.height = KairoExportSettings.nativeHeight
                            }
                            if !KairoExportSettings.mp4Fps.contains(draft.fps) {
                                draft.fps = KairoClient.isLightMode ? 30 : 60
                            }
                        }
                    }
                ),
                options: [
                    KairoSegmentOption(value: KairoExportFormat.mp4, title: "MP4 Video", icon: .film),
                    KairoSegmentOption(value: KairoExportFormat.gif, title: "Animated GIF", icon: .image),
                ],
                size: .compact
            )

            KairoInspectorSection("Resolution & Frame Rate") {
                let heights = draft.format == .mp4 ? KairoExportSettings.mp4Heights : KairoExportSettings.gifHeights
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: heights.count), spacing: SpacingTokens.xs) {
                    ForEach(heights, id: \.self) { height in
                        KairoChoiceChip(
                            KairoExportSettings.heightLabel(height),
                            isSelected: draft.height == height
                        ) {
                            draft.height = height
                        }
                    }
                }

                let fpsChoices = draft.format == .mp4 ? KairoExportSettings.mp4Fps : KairoExportSettings.gifFps
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: min(4, fpsChoices.count)), spacing: SpacingTokens.xs) {
                    ForEach(fpsChoices, id: \.self) { fps in
                        KairoChoiceChip("\(fps) fps", isSelected: draft.fps == fps) {
                            draft.fps = fps
                        }
                    }
                }
            }

            if draft.format == .mp4 {
                KairoInspectorSection("Quality & Codec") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 2), spacing: SpacingTokens.xs) {
                        ForEach(KairoExportQuality.allCases, id: \.self) { quality in
                            KairoChoiceChip(quality.label, isSelected: draft.quality == quality) {
                                draft.quality = quality
                            }
                        }
                    }

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3), spacing: SpacingTokens.xs) {
                        ForEach(KairoExportCodec.allCases, id: \.self) { codec in
                            KairoChoiceChip(codec.label, isSelected: draft.codec == codec) {
                                draft.codec = codec
                                if !draft.supportsTargetSize {
                                    fitToSizeEnabled = false
                                    draft.targetMb = nil
                                }
                            }
                        }
                    }

                    if draft.supportsTargetSize {
                        KairoToggleRow("Fit to target file size", isOn: $fitToSizeEnabled)
                            .onChange(of: fitToSizeEnabled) { _, on in
                                draft.targetMb = on ? UInt32(targetMbValue.rounded()) : nil
                            }

                        if fitToSizeEnabled {
                            KairoSlider(
                                "Target Size",
                                value: $targetMbValue,
                                in: 2...250,
                                step: 1,
                                defaultValue: 10,
                                format: { "\(Int($0.rounded())) MB" }
                            )
                            .onChange(of: targetMbValue) { _, mb in
                                if fitToSizeEnabled {
                                    draft.targetMb = UInt32(mb.rounded())
                                }
                            }
                        }
                    }
                }
            } else {
                KairoInspectorSection("GIF Options") {
                    KairoToggleRow("Loop endlessly", isOn: $draft.gifLoop)
                }
            }

            if let est = model.exportEstimate {
                estimateSummary(est)
            }

            HStack(spacing: SpacingTokens.sm) {
                KairoButton("Save As…", icon: .folderOpen, variant: .secondary, size: .compact) {
                    chooseOutputAndExport()
                }

                Spacer()

                KairoButton("Export & Copy", icon: .copy, variant: .secondary, size: .compact) {
                    model.startExport(settings: draft, outputPath: nil, copyWhenDone: true)
                }

                KairoButton("Export", icon: .download, variant: .primary, size: .compact) {
                    model.startExport(settings: draft, outputPath: nil, copyWhenDone: false)
                }
            }
        }
    }

    private func estimateSummary(_ est: ExportEstimateDto) -> some View {
        VStack(alignment: .leading, spacing: SpacingTokens.xs) {
            HStack {
                Text("\(est.outputWidth) × \(est.outputHeight)")
                    .font(TypographyTokens.monoSmall)
                    .foregroundStyle(ColorTokens.contentPrimary)
                Text("·")
                    .foregroundStyle(ColorTokens.contentDimmed)
                Text(String(format: "%.1fs", est.durationSecs))
                    .font(TypographyTokens.monoSmall)
                    .foregroundStyle(ColorTokens.contentSecondary)
                Text("·")
                    .foregroundStyle(ColorTokens.contentDimmed)
                Text(String(format: "~%.1f MB", est.estimatedMb))
                    .font(TypographyTokens.monoSmall)
                    .foregroundStyle(ColorTokens.accentPrimary)
                Spacer()
                Text(est.effectiveCodec.uppercased())
                    .font(TypographyTokens.monoSmall)
                    .foregroundStyle(ColorTokens.contentDimmed)
            }

            if est.codecUpgradedToHevc {
                Text("Output exceeds H.264 hardware limits — automatically using HEVC.")
                    .font(TypographyTokens.caption)
                    .foregroundStyle(ColorTokens.contentSecondary)
            }

            if est.encoderDownscaled {
                Text("Output was scaled to fit the Mac hardware encoder ceiling.")
                    .font(TypographyTokens.caption)
                    .foregroundStyle(ColorTokens.contentSecondary)
            }
        }
        .padding(SpacingTokens.sm)
        .background(ColorTokens.secondary)
        .clipShape(.rect(cornerRadius: RadiusTokens.sm, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: RadiusTokens.sm, style: .continuous)
                .strokeBorder(ColorTokens.borderPrimary, lineWidth: BorderTokens.hairlineBorder)
        }
    }

    private func exportingView(progress: Double) -> some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            VStack(alignment: .leading, spacing: SpacingTokens.sm) {
                HStack {
                    Text("Rendering & Encoding…")
                        .font(TypographyTokens.sectionTitle)
                        .foregroundStyle(ColorTokens.contentPrimary)
                    Spacer()
                    Text(String(format: "%.0f%%", progress * 100))
                        .font(TypographyTokens.monoSmall)
                        .foregroundStyle(ColorTokens.accentPrimary)
                }

                ProgressView(value: progress)
                    .tint(ColorTokens.accentPrimary)

                if let eta = model.exportState.etaText {
                    Text(eta)
                        .font(TypographyTokens.caption)
                        .foregroundStyle(ColorTokens.contentDimmed)
                }
            }
            .padding(SpacingTokens.md)
            .background(ColorTokens.editorCardSurface)
            .clipShape(.rect(cornerRadius: RadiusTokens.md, style: .continuous))

            HStack {
                Spacer()
                KairoButton("Cancel Export", icon: .x, variant: .secondary, size: .compact) {
                    model.cancelExport()
                }
            }
        }
    }

    private func completedView(stats: ExportStatsDto) -> some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            KairoInspectorSection("Export Complete") {
                HStack {
                    KairoIconView(.check, size: LayoutTokens.Controls.compactIconSize)
                        .foregroundStyle(ColorTokens.trackVoiceOver)
                    Text(URL(fileURLWithPath: stats.outputPath).lastPathComponent)
                        .font(TypographyTokens.sectionTitle)
                        .foregroundStyle(ColorTokens.contentPrimary)
                        .lineLimit(1)
                }

                Text(
                    "\(stats.width)×\(stats.height) · \(EditorTimecodeFormatter.fileSize(bytes: stats.bytes)) · Rendered in \(String(format: "%.1fs", stats.seconds)) (\(String(format: "%.1f×", stats.speedMultiplier)) realtime)"
                )
                .font(TypographyTokens.caption)
                .foregroundStyle(ColorTokens.contentSecondary)
            }

            HStack(spacing: SpacingTokens.sm) {
                KairoButton("Copy File", icon: .copy, variant: .secondary, size: .compact) {
                    model.copyFileToClipboard(path: stats.outputPath)
                }
                KairoButton("Reveal in Finder", icon: .folderOpen, variant: .secondary, size: .compact) {
                    model.revealInFinder(path: stats.outputPath)
                }
                KairoButton("Open", icon: .externalLink, variant: .primary, size: .compact) {
                    model.openExportedFile(path: stats.outputPath)
                }
                Spacer()
                KairoButton("Export Again", variant: .secondary, size: .compact) {
                    model.dismissExportResult()
                }
            }
        }
    }

    private func failedView(message: String) -> some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            KairoInspectorSection("Export Failed") {
                HStack(alignment: .top, spacing: SpacingTokens.sm) {
                    KairoIconView(.triangleAlert, size: LayoutTokens.Controls.compactIconSize)
                        .foregroundStyle(ColorTokens.trackWarning)
                    Text(message)
                        .font(TypographyTokens.inspectorLabel)
                        .foregroundStyle(ColorTokens.contentPrimary)
                }
            }

            HStack {
                Spacer()
                KairoButton("Back to Settings", variant: .primary, size: .compact) {
                    model.dismissExportResult()
                }
            }
        }
    }

    private func chooseOutputAndExport() {
        let panel = NSSavePanel()
        panel.title = "Export Video"
        panel.nameFieldStringValue = "\(model.windowTitle).\(draft.fileExtension)"
        if let utType = UTType(filenameExtension: draft.fileExtension) {
            panel.allowedContentTypes = [utType]
        }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        model.startExport(settings: draft, outputPath: url.path, copyWhenDone: false)
    }
}
