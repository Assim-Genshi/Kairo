import SwiftUI
import KairoDesignSystem
import KairoKit

/// Contextual inspector for a selected camera layout override range.
public struct LayoutInspectorView: View {
    private let model: EditorModel
    private let layoutID: UInt64

    public init(model: EditorModel, layoutID: UInt64) {
        self.model = model
        self.layoutID = layoutID
    }

    private var layout: KairoLayoutRange? {
        model.project.timeline.layouts.first { $0.id == layoutID }
    }

    public var body: some View {
        if let layout {
            VStack(alignment: .leading, spacing: SpacingTokens.md) {
                KairoInspectorSection("Layout Mode") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3), spacing: SpacingTokens.xs) {
                        ForEach(KairoLayoutKind.allCases, id: \.self) { kind in
                            KairoChoiceChip(kind.label, isSelected: layout.kind == kind) {
                                mutateLayout { $0.kind = kind }
                            }
                        }
                    }
                }

                if layout.kind == .both {
                    KairoInspectorSection("Range Camera Overrides") {
                        KairoToggleRow(
                            "Custom Camera Size",
                            isOn: Binding(
                                get: { layout.cameraSize != nil },
                                set: { on in
                                    mutateLayout { $0.cameraSize = on ? model.project.style.camera.size : nil }
                                }
                            )
                        )

                        if let size = layout.cameraSize {
                            KairoSlider(
                                "Bubble Size",
                                value: Binding(
                                    get: { size },
                                    set: { v in mutateLayout(coalesce: true) { $0.cameraSize = v } }
                                ),
                                in: 0.12...0.65,
                                defaultValue: 0.35,
                                format: { "\(Int(($0 * 100).rounded()))%" }
                            )
                        }

                        KairoToggleRow(
                            "Custom Position",
                            isOn: Binding(
                                get: { layout.cameraPosition != nil },
                                set: { on in
                                    mutateLayout { $0.cameraPosition = on ? model.project.style.camera.position : nil }
                                }
                            )
                        )

                        if let pos = layout.cameraPosition {
                            KairoSlider(
                                "Position X",
                                value: Binding(
                                    get: { pos.x },
                                    set: { x in mutateLayout(coalesce: true) { $0.cameraPosition = KairoVec2(x: x, y: pos.y) } }
                                ),
                                in: 0...1,
                                defaultValue: 1,
                                format: { "\(Int(($0 * 100).rounded()))%" }
                            )

                            KairoSlider(
                                "Position Y",
                                value: Binding(
                                    get: { pos.y },
                                    set: { y in mutateLayout(coalesce: true) { $0.cameraPosition = KairoVec2(x: pos.x, y: y) } }
                                ),
                                in: 0...1,
                                defaultValue: 1,
                                format: { "\(Int(($0 * 100).rounded()))%" }
                            )
                        }
                    }
                }
            }
        }
    }

    private func mutateLayout(coalesce: Bool = false, _ transform: (inout KairoLayoutRange) -> Void) {
        model.mutateProject(coalesce: coalesce, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.layouts.firstIndex(where: { $0.id == layoutID }) else { return }
            transform(&draft.timeline.layouts[idx])
        }
    }
}
