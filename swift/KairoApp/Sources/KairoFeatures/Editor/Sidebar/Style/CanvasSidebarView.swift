import AppKit
import SwiftUI
import UniformTypeIdentifiers
import KairoDesignSystem
import KairoKit

/// Visual Canvas & Background inspector: live procedural wallpapers, gradient presets & stops,
/// solid color, custom/desktop image import, padding, corners, aspect ratio, device mockup,
/// crop mode, shadow, and inner inset border.
public struct CanvasSidebarView: View {
    private let model: EditorModel
    private let wallpaperCatalog = EditorWallpaperCatalog.shared
    private let recentBackgrounds = EditorRecentBackgroundStore.shared

    public init(model: EditorModel) {
        self.model = model
    }

    private var style: KairoStyle { model.project.style }

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            backgroundSection
            frameSection
            aspectAndDeviceSection
            shadowSection
            insetSection
        }
    }

    // MARK: - Background

    private static let backgroundKindOptions: [KairoSegmentOption<KairoBackground.Kind>] = [
        KairoSegmentOption(value: .wallpaper, title: KairoBackground.Kind.wallpaper.label),
        KairoSegmentOption(value: .gradient, title: KairoBackground.Kind.gradient.label),
        KairoSegmentOption(value: .color, title: KairoBackground.Kind.color.label),
    ]

    private var activeBackgroundTab: KairoBackground.Kind {
        style.background.kind == .image ? .wallpaper : style.background.kind
    }

    private var backgroundSection: some View {
        KairoInspectorSection("Background") {
            KairoSegmentedTabs(
                selection: Binding(
                    get: { activeBackgroundTab },
                    set: { switchBackgroundKind(to: $0) }
                ),
                options: Self.backgroundKindOptions,
                size: .compact
            )
            .frame(maxWidth: .infinity)

            switch style.background {
            case .wallpaper(let activeID):
                wallpaperGrid(activeID: activeID)
            case .gradient(let angle, let stops):
                gradientControls(angle: angle, stops: stops)
            case .color(let hex):
                KairoColorSwatchButton(
                    "Background Color",
                    selection: Binding(
                        get: { hex.swiftUIColor },
                        set: { newColor in
                            model.mutateProject(coalesce: true, rebuildAudio: false) { draft in
                                draft.style.background = .color(color: KairoHexColor(swiftUIColor: newColor))
                            }
                        }
                    ),
                    hexLabel: hex.hexString
                )
            case .image:
                wallpaperGrid(activeID: nil)
            }

            KairoSlider(
                "Background Blur",
                value: Binding(
                    get: { style.backgroundBlur },
                    set: { value in
                        model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.backgroundBlur = value }
                    }
                ),
                in: 0...30,
                defaultValue: 0,
                format: { String(format: "%.0f px", $0) }
            )
        }
    }

    private func wallpaperGrid(activeID: String?) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3), spacing: SpacingTokens.xs) {
            ForEach(wallpaperCatalog.wallpapers, id: \.id) { wallpaper in
                KairoMediaChip(
                    wallpaper.name,
                    ratio: .fourByThree,
                    titlePlacement: .noTitle,
                    isSelected: wallpaper.id == activeID
                ) {
                    model.mutateProject(rebuildAudio: false) { draft in
                        draft.style.background = .wallpaper(id: wallpaper.id)
                    }
                } media: {
                    if let thumb = wallpaperCatalog.thumbnails[wallpaper.id] {
                        Image(nsImage: thumb)
                            .resizable()
                            .scaledToFill()
                    } else {
                        ColorTokens.secondary
                    }
                }
                .onAppear {
                    wallpaperCatalog.loadThumbnailIfNeeded(id: wallpaper.id)
                }
            }

            let isDesktopSelected = style.background.kind == .image
                && recentBackgrounds.desktopWallpaperURL != nil
                && model.activeCustomImageURL?.standardizedFileURL == recentBackgrounds.desktopWallpaperURL?.standardizedFileURL

            KairoMediaChip(
                "Desktop Wallpaper",
                ratio: .fourByThree,
                titlePlacement: .noTitle,
                isSelected: isDesktopSelected
            ) {
                model.importDesktopWallpaper()
                recentBackgrounds.loadDesktopWallpaperIfNeeded()
            } media: {
                desktopWallpaperChipMedia
            }
            .onAppear {
                recentBackgrounds.loadDesktopWallpaperIfNeeded()
            }

            ForEach(recentBackgrounds.urls, id: \.self) { url in
                let isSelected = style.background.kind == .image
                    && model.activeCustomImageURL?.standardizedFileURL == url.standardizedFileURL

                KairoMediaChip(
                    url.lastPathComponent,
                    ratio: .fourByThree,
                    titlePlacement: .noTitle,
                    isSelected: isSelected
                ) {
                    if FileManager.default.fileExists(atPath: url.path) {
                        model.importImageBackground(from: url)
                    } else {
                        recentBackgrounds.removeImage(url)
                        model.postStatus("Image file no longer exists")
                    }
                } media: {
                    ColorTokens.secondary
                        .overlay {
                            if let thumb = recentBackgrounds.thumbnails[url] {
                                Image(nsImage: thumb)
                                    .resizable()
                                    .scaledToFill()
                            }
                        }
                        .clipped()
                }
                .onAppear {
                    recentBackgrounds.loadThumbnailIfNeeded(for: url)
                }
            }

            KairoGhostActionChip(
                "Upload image…",
                icon: .image,
                ratio: .fourByThree
            ) {
                pickImageFile()
            }
        }
    }

    private func gradientControls(angle: Double, stops: [KairoGradientStop]) -> some View {
        VStack(alignment: .leading, spacing: SpacingTokens.sm) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3), spacing: SpacingTokens.xs) {
                ForEach(KairoGradientPreset.all) { preset in
                    KairoMediaChip(
                        preset.name,
                        ratio: .fourByThree,
                        titlePlacement: .noTitle,
                        isSelected: style.background == preset.background
                    ) {
                        model.mutateProject(rebuildAudio: false) { $0.style.background = preset.background }
                    } media: {
                        LinearGradient(
                            stops: preset.stops.map { Gradient.Stop(color: $0.color.swiftUIColor, location: $0.position) },
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    }
                }
            }

            if stops.count >= 2 {
                KairoColorSwatchButton(
                    "Start Color",
                    selection: Binding(
                        get: { stops[0].color.swiftUIColor },
                        set: { next in
                            var updated = stops
                            updated[0].color = KairoHexColor(swiftUIColor: next)
                            model.mutateProject(coalesce: true, rebuildAudio: false) {
                                $0.style.background = .gradient(angle: angle, stops: updated)
                            }
                        }
                    ),
                    hexLabel: stops[0].color.hexString
                )

                KairoColorSwatchButton(
                    "End Color",
                    selection: Binding(
                        get: { stops[stops.count - 1].color.swiftUIColor },
                        set: { next in
                            var updated = stops
                            updated[updated.count - 1].color = KairoHexColor(swiftUIColor: next)
                            model.mutateProject(coalesce: true, rebuildAudio: false) {
                                $0.style.background = .gradient(angle: angle, stops: updated)
                            }
                        }
                    ),
                    hexLabel: stops[stops.count - 1].color.hexString
                )
            }

            KairoSlider(
                "Angle",
                value: Binding(
                    get: { angle },
                    set: { nextAngle in
                        model.mutateProject(coalesce: true, rebuildAudio: false) {
                            $0.style.background = .gradient(angle: nextAngle, stops: stops)
                        }
                    }
                ),
                in: 0...360,
                defaultValue: 135,
                format: { "\(Int($0.rounded()))°" }
            )
        }
    }

    // MARK: - Frame, Aspect, Device, Crop

    private var frameSection: some View {
        KairoInspectorSection("Screen Frame") {
            KairoSlider(
                "Padding",
                value: Binding(
                    get: { style.padding },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.padding = v } }
                ),
                in: 0...30,
                defaultValue: 10,
                format: { String(format: "%.0f%%", $0) }
            )

            KairoSlider(
                "Corner Radius",
                value: Binding(
                    get: { style.cornerRadius },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.cornerRadius = v } }
                ),
                in: 0...48,
                defaultValue: 12,
                format: { String(format: "%.0f px", $0) }
            )

            HStack(spacing: SpacingTokens.xs) {
                KairoButton(
                    "Crop Screen",
                    icon: .crop,
                    variant: .secondary,
                    size: .compact
                ) {
                    model.isCropMode = true
                }

                if !style.crop.isFullUnit {
                    KairoButton("Reset", variant: .secondary, size: .compact) {
                        model.mutateProject(rebuildAudio: false) { $0.style.crop = .unit }
                    }
                }
            }
        }
    }

    private var aspectAndDeviceSection: some View {
        KairoInspectorSection("Aspect & Device") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 4), spacing: SpacingTokens.sm) {
                ForEach(KairoAspect.presets) { preset in
                    KairoVisualChip(
                        preset.shortLabel,
                        ratio: .square,
                        titlePlacement: .outside,
                        isSelected: style.aspect == preset.aspect
                    ) {
                        model.mutateProject(rebuildAudio: false) { $0.style.aspect = preset.aspect }
                    } content: { _, _ in
                        aspectPreviewBox(for: preset.aspect)
                    }
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 4), spacing: SpacingTokens.sm) {
                ForEach(KairoDeviceFrame.allCases, id: \.self) { device in
                    KairoIconChip(
                        device.label,
                        icon: iconForDevice(device),
                        ratio: .square,
                        titlePlacement: .outside,
                        isSelected: style.device == device
                    ) {
                        model.mutateProject(rebuildAudio: false) { $0.style.device = device }
                    }
                }
            }
        }
    }

    private func aspectPreviewBox(for aspect: KairoAspect) -> some View {
        GeometryReader { proxy in
            let maxSide = max(8, min(proxy.size.width, proxy.size.height) - (LayoutTokens.Chip.aspectBoxInset * 2))
            let ratio = CGFloat(aspect.numericRatio ?? (4.0 / 3.0))
            let boxWidth = ratio >= 1 ? maxSide : maxSide * ratio
            let boxHeight = ratio >= 1 ? maxSide / ratio : maxSide

            RoundedRectangle(cornerRadius: LayoutTokens.Chip.aspectBoxCornerRadius, style: .continuous)
                .fill(ColorTokens.primary)
                .kairoDepthShade(cornerRadius: LayoutTokens.Chip.aspectBoxCornerRadius)
                .kairoReflectionBorder(cornerRadius: LayoutTokens.Chip.aspectBoxCornerRadius)
                .overlay {
                    if aspect == .auto {
                        KairoIconView(.sparkles, size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs)
                            .foregroundStyle(ColorTokens.contentSecondary)
                    }
                }
                .shadow(
                    color: ColorTokens.shadowControl,
                    radius: ShadowTokens.controlBlur,
                    y: ShadowTokens.controlOffsetY
                )
                .frame(width: boxWidth, height: boxHeight)
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
    }

    // MARK: - Shadow & Inset

    private var shadowSection: some View {
        KairoInspectorSection("Drop Shadow") {
            KairoSlider(
                "Intensity",
                value: Binding(
                    get: { style.shadow.intensity },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.shadow.intensity = v } }
                ),
                in: 0...1,
                defaultValue: 0.75,
                format: { "\(Int(($0 * 100).rounded()))%" }
            )

            KairoSlider(
                "Blur",
                value: Binding(
                    get: { style.shadow.blur },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.shadow.blur = v } }
                ),
                in: 0...60,
                defaultValue: 20,
                format: { "\(Int($0.rounded())) px" }
            )

            KairoSlider(
                "Distance",
                value: Binding(
                    get: { style.shadow.distance },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.shadow.distance = v } }
                ),
                in: 0...60,
                defaultValue: 25,
                format: { "\(Int($0.rounded())) px" }
            )

            KairoSlider(
                "Angle",
                value: Binding(
                    get: { style.shadow.angle },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.shadow.angle = v } }
                ),
                in: 0...360,
                defaultValue: 90,
                format: { "\(Int($0.rounded()))°" }
            )
        }
    }

    private var insetSection: some View {
        KairoInspectorSection("Inner Border (Inset)") {
            KairoSlider(
                "Thickness",
                value: Binding(
                    get: { style.inset.padding },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.inset.padding = v } }
                ),
                in: 0...24,
                defaultValue: 0,
                format: { "\(Int($0.rounded())) px" }
            )

            if style.inset.padding > 0.1 {
                KairoColorSwatchButton(
                    "Border Color",
                    selection: Binding(
                        get: { style.inset.color.swiftUIColor },
                        set: { next in
                            model.mutateProject(coalesce: true, rebuildAudio: false) {
                                $0.style.inset.color = KairoHexColor(swiftUIColor: next)
                            }
                        }
                    ),
                    hexLabel: style.inset.color.hexString
                )

                KairoSlider(
                    "Opacity",
                    value: Binding(
                        get: { style.inset.alpha },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.inset.alpha = v } }
                    ),
                    in: 0...1,
                    defaultValue: 0.5,
                    format: { "\(Int(($0 * 100).rounded()))%" }
                )
            }
        }
    }

    private func switchBackgroundKind(to kind: KairoBackground.Kind) {
        guard style.background.kind != kind else { return }
        switch kind {
        case .wallpaper:
            let id = wallpaperCatalog.wallpapers.first?.id ?? "aurora"
            model.mutateProject(rebuildAudio: false) { $0.style.background = .wallpaper(id: id) }
        case .gradient:
            model.mutateProject(rebuildAudio: false) { $0.style.background = KairoGradientPreset.all[0].background }
        case .color:
            model.mutateProject(rebuildAudio: false) { $0.style.background = .color(color: KairoHexColor(r: 20, g: 22, b: 28)) }
        case .image:
            pickImageFile()
        }
    }

    private func pickImageFile() {
        let panel = NSOpenPanel()
        panel.title = "Choose Background Image"
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        if model.importImageBackground(from: url) {
            recentBackgrounds.recordUploadedImage(url)
        }
    }

    @ViewBuilder
    private var desktopWallpaperChipMedia: some View {
        if let thumb = recentBackgrounds.desktopWallpaperThumbnail {
            ColorTokens.secondary
                .overlay {
                    Image(nsImage: thumb)
                        .resizable()
                        .scaledToFill()
                }
                .clipped()
                .overlay(alignment: .bottomTrailing) {
                    KairoIconView(.monitor, size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs)
                        .foregroundStyle(Color.white)
                        .padding(SpacingTokens.xxs)
                        .background(ColorTokens.pickerDim)
                        .clipShape(.rect(cornerRadius: RadiusTokens.xs, style: .continuous))
                        .padding(SpacingTokens.xs)
                }
        } else {
            ColorTokens.secondary
                .overlay {
                    VStack(spacing: SpacingTokens.xxs) {
                        KairoIconView(.monitor, size: LayoutTokens.Chip.ghostIconSize)
                        Text("Desktop")
                            .font(TypographyTokens.caption)
                    }
                    .foregroundStyle(ColorTokens.contentSecondary)
                }
        }
    }

    private func iconForDevice(_ device: KairoDeviceFrame) -> KairoIcon {
        switch device {
        case .none: return .ban
        case .laptop: return .laptop
        case .phone: return .smartphone
        case .tablet: return .tablet
        }
    }
}
