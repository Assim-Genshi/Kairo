import SwiftUI
import KairoDesignSystem
import KairoKit

/// Contextual inspector for a selected privacy mask or spotlight highlight region,
/// including non-destructive exposure warning controls (Jump / Cut / Dismiss).
public struct MaskInspectorView: View {
    private let model: EditorModel
    private let maskID: UInt64

    public init(model: EditorModel, maskID: UInt64) {
        self.model = model
        self.maskID = maskID
    }

    private var mask: KairoMask? {
        model.project.timeline.masks.first { $0.id == maskID }
    }

    public var body: some View {
        if let mask {
            let exposures = model.activeExposures(forMaskID: mask.id)

            VStack(alignment: .leading, spacing: SpacingTokens.md) {
                if !exposures.isEmpty {
                    KairoInspectorSection("Exposure Warnings") {
                        Text("Content under this mask shifted noticeably during the spans below. Preview each moment before cutting or dismissing.")
                            .font(TypographyTokens.caption)
                            .foregroundStyle(ColorTokens.contentSecondary)

                        VStack(spacing: SpacingTokens.xs) {
                            ForEach(Array(exposures.enumerated()), id: \.offset) { _, exposure in
                                exposureRow(exposure)
                            }
                        }
                    }
                }

                KairoInspectorSection("Mask Effect") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3), spacing: SpacingTokens.xs) {
                        ForEach(KairoMaskKind.allCases, id: \.self) { kind in
                            KairoChoiceChip(kind.label, isSelected: mask.kind == kind) {
                                mutateMask { item in
                                    item.kind = kind
                                    item.amount = kind.defaultAmount
                                }
                            }
                        }
                    }

                    if mask.kind == .highlight {
                        KairoSlider(
                            "Dim Surroundings",
                            value: Binding(
                                get: { mask.amount },
                                set: { v in mutateMask(coalesce: true) { $0.amount = v } }
                            ),
                            in: 0.1...0.95,
                            defaultValue: 0.6,
                            format: { "\(Int(($0 * 100).rounded()))%" }
                        )
                    } else {
                        KairoSlider(
                            mask.kind == .blur ? "Blur Strength" : "Block Size",
                            value: Binding(
                                get: { mask.amount },
                                set: { v in mutateMask(coalesce: true) { $0.amount = v } }
                            ),
                            in: 4...48,
                            defaultValue: mask.kind.defaultAmount,
                            format: { "\(Int($0.rounded())) px" }
                        )
                    }

                    KairoSlider(
                        "Corner Radius",
                        value: Binding(
                            get: { mask.radius },
                            set: { v in mutateMask(coalesce: true) { $0.radius = v } }
                        ),
                        in: 0...40,
                        defaultValue: 10,
                        format: { "\(Int($0.rounded())) px" }
                    )
                }

                KairoInspectorSection("Region") {
                    Text("Drag the amber box or its corner handles directly on the preview to position and resize this mask.")
                        .font(TypographyTokens.caption)
                        .foregroundStyle(ColorTokens.contentSecondary)

                    HStack {
                        metricBadge("X", "\(Int((mask.rect.x * 100).rounded()))%")
                        metricBadge("Y", "\(Int((mask.rect.y * 100).rounded()))%")
                        metricBadge("W", "\(Int((mask.rect.w * 100).rounded()))%")
                        metricBadge("H", "\(Int((mask.rect.h * 100).rounded()))%")
                    }
                }
            }
        }
    }

    private func exposureRow(_ exposure: ExposureDto) -> some View {
        let startText = EditorTimecodeFormatter.timecode(ms: exposure.startPlaybackMs)
        let endText = EditorTimecodeFormatter.timecode(ms: exposure.endPlaybackMs)
        let durationText = EditorTimecodeFormatter.compactDuration(
            ms: max(0, exposure.endPlaybackMs - exposure.startPlaybackMs)
        )

        return VStack(alignment: .leading, spacing: SpacingTokens.xs) {
            HStack(spacing: SpacingTokens.xs) {
                KairoIconView(.triangleAlert, size: LayoutTokens.Controls.compactIconSize - SpacingTokens.xs)
                    .foregroundStyle(ColorTokens.trackWarning)

                Text("\(startText) – \(endText)")
                    .font(TypographyTokens.monoSmall)
                    .foregroundStyle(ColorTokens.contentPrimary)

                Spacer()

                Text(durationText)
                    .font(TypographyTokens.caption)
                    .foregroundStyle(ColorTokens.contentSecondary)
            }

            HStack(spacing: SpacingTokens.xs) {
                KairoButton("Jump", variant: .secondary, size: .compact) {
                    model.seek(toPlaybackMs: exposure.startPlaybackMs)
                }

                KairoButton("Cut", variant: .primary, size: .compact) {
                    model.seek(toPlaybackMs: exposure.startPlaybackMs)
                    model.cutExposure(exposure)
                }

                KairoButton("Dismiss", variant: .secondary, size: .compact) {
                    model.dismissExposure(exposure)
                }
            }
        }
        .padding(SpacingTokens.sm)
        .background(ColorTokens.primary)
        .clipShape(.rect(cornerRadius: RadiusTokens.sm, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: RadiusTokens.sm, style: .continuous)
                .strokeBorder(ColorTokens.borderPrimary, lineWidth: BorderTokens.hairlineBorder)
        }
    }

    private func metricBadge(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
            Text(label)
                .font(TypographyTokens.caption)
                .foregroundStyle(ColorTokens.contentDimmed)
            Text(value)
                .font(TypographyTokens.monoSmall)
                .foregroundStyle(ColorTokens.contentPrimary)
        }
        .padding(SpacingTokens.xs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ColorTokens.secondary)
        .clipShape(.rect(cornerRadius: RadiusTokens.xs, style: .continuous))
    }

    private func mutateMask(coalesce: Bool = false, _ transform: (inout KairoMask) -> Void) {
        model.mutateProject(coalesce: coalesce, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.masks.firstIndex(where: { $0.id == maskID }) else { return }
            transform(&draft.timeline.masks[idx])
        }
    }
}
