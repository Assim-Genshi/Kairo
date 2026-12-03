import SwiftUI
import KairoDesignSystem
import KairoKit

/// Visual Camera Bubble inspector: visibility, mirror, 5 shapes, size/roundness/aspect,
/// zoom scale, border & shadow, and an interactive 3×3 anchor grid.
public struct CameraSidebarView: View {
    private let model: EditorModel

    public init(model: EditorModel) {
        self.model = model
    }

    private var camera: KairoCameraStyle { model.project.style.camera }

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            if !model.recording.hasCamera {
                KairoInspectorSection("No Camera Track") {
                    Text("This recording has no webcam track. Changes below still save with style presets.")
                        .font(TypographyTokens.caption)
                        .foregroundStyle(ColorTokens.contentSecondary)
                }
            }

            KairoInspectorSection("Bubble Style") {
                KairoToggleRow(
                    "Hide Camera",
                    isOn: Binding(
                        get: { camera.hide },
                        set: { v in model.mutateProject(rebuildAudio: false) { $0.style.camera.hide = v } }
                    )
                )

                KairoToggleRow(
                    "Mirror Horizontally",
                    isOn: Binding(
                        get: { camera.mirror },
                        set: { v in model.mutateProject(rebuildAudio: false) { $0.style.camera.mirror = v } }
                    )
                )

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3), spacing: SpacingTokens.xs) {
                    ForEach(KairoCameraShape.allCases, id: \.self) { shape in
                        KairoChoiceChip(shape.label, isSelected: camera.shape == shape) {
                            model.mutateProject(rebuildAudio: false) { $0.style.camera.shape = shape }
                        }
                    }
                }

                KairoSlider(
                    "Size",
                    value: Binding(
                        get: { camera.size },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.camera.size = v } }
                    ),
                    in: 0.12...0.65,
                    defaultValue: 0.35,
                    format: { "\(Int(($0 * 100).rounded()))%" }
                )

                if camera.shape.usesRoundness {
                    KairoSlider(
                        "Roundness",
                        value: Binding(
                            get: { camera.roundness },
                            set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.camera.roundness = v } }
                        ),
                        in: 0...0.5,
                        defaultValue: 0.25,
                        format: { "\(Int(($0 * 200).rounded()))%" }
                    )
                }

                if !camera.shape.isSquare {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 2), spacing: SpacingTokens.xs) {
                        ForEach(KairoCameraAspect.allCases, id: \.self) { aspect in
                            KairoChoiceChip(aspect.label, isSelected: camera.aspect == aspect) {
                                model.mutateProject(rebuildAudio: false) { $0.style.camera.aspect = aspect }
                            }
                        }
                    }
                }

                KairoSlider(
                    "Scale While Zoomed",
                    value: Binding(
                        get: { camera.zoomScale },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.camera.zoomScale = v } }
                    ),
                    in: 0.3...1.2,
                    defaultValue: 0.7,
                    format: { "\(Int(($0 * 100).rounded()))%" }
                )
            }

            KairoInspectorSection("Position") {
                anchorGrid

                KairoSlider(
                    "Horizontal (X)",
                    value: Binding(
                        get: { camera.position.x },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.camera.position.x = v } }
                    ),
                    in: 0...1,
                    defaultValue: 1,
                    format: { "\(Int(($0 * 100).rounded()))%" }
                )

                KairoSlider(
                    "Vertical (Y)",
                    value: Binding(
                        get: { camera.position.y },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.camera.position.y = v } }
                    ),
                    in: 0...1,
                    defaultValue: 1,
                    format: { "\(Int(($0 * 100).rounded()))%" }
                )
            }

            KairoInspectorSection("Border & Shadow") {
                KairoToggleRow(
                    "Drop Shadow",
                    isOn: Binding(
                        get: { camera.shadow },
                        set: { v in model.mutateProject(rebuildAudio: false) { $0.style.camera.shadow = v } }
                    )
                )

                KairoSlider(
                    "Border Width",
                    value: Binding(
                        get: { camera.border },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.camera.border = v } }
                    ),
                    in: 0...16,
                    defaultValue: 0,
                    format: { "\(Int($0.rounded())) px" }
                )

                if camera.border > 0.1 {
                    KairoColorSwatchButton(
                        "Border Color",
                        selection: Binding(
                            get: { camera.borderColor.swiftUIColor },
                            set: { next in
                                model.mutateProject(coalesce: true, rebuildAudio: false) {
                                    $0.style.camera.borderColor = KairoHexColor(swiftUIColor: next)
                                }
                            }
                        ),
                        hexLabel: camera.borderColor.hexString
                    )
                }
            }
        }
    }

    private var anchorGrid: some View {
        let positions: [Double] = [0.0, 0.5, 1.0]
        return VStack(spacing: SpacingTokens.xs) {
            ForEach(positions, id: \.self) { y in
                HStack(spacing: SpacingTokens.xs) {
                    ForEach(positions, id: \.self) { x in
                        let isSelected = abs(camera.position.x - x) < 0.08 && abs(camera.position.y - y) < 0.08
                        Button {
                            model.mutateProject(rebuildAudio: false) { draft in
                                draft.style.camera.position = KairoVec2(x: x, y: y)
                            }
                        } label: {
                            RoundedRectangle(cornerRadius: RadiusTokens.xs, style: .continuous)
                                .fill(isSelected ? ColorTokens.accentPrimary : ColorTokens.secondary)
                                .frame(height: LayoutTokens.Editor.anchorGridButtonSize)
                                .overlay {
                                    Circle()
                                        .fill(isSelected ? Color.white : ColorTokens.contentDimmed)
                                        .frame(width: 6, height: 6)
                                }
                                .overlay {
                                    RoundedRectangle(cornerRadius: RadiusTokens.xs, style: .continuous)
                                        .strokeBorder(
                                            isSelected ? ColorTokens.borderAccent : ColorTokens.borderPrimary,
                                            lineWidth: BorderTokens.hairlineBorder
                                        )
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
