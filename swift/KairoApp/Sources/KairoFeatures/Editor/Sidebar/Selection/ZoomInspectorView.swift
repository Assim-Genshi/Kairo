import SwiftUI
import KairoDesignSystem
import KairoKit

/// Contextual inspector for a selected zoom block: mode, scale, edge snapping, instant cut, and manual target coordinates.
public struct ZoomInspectorView: View {
    private let model: EditorModel
    private let zoomID: UInt64

    public init(model: EditorModel, zoomID: UInt64) {
        self.model = model
        self.zoomID = zoomID
    }

    private var zoom: KairoZoom? {
        model.project.timeline.zooms.first { $0.id == zoomID }
    }

    public var body: some View {
        if let zoom {
            VStack(alignment: .leading, spacing: SpacingTokens.md) {
                KairoInspectorSection("Zoom Behavior") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3), spacing: SpacingTokens.xs) {
                        ForEach(KairoZoomMode.Kind.allCases, id: \.self) { kind in
                            KairoChoiceChip(kind.label, isSelected: zoom.mode.kind == kind) {
                                mutateZoom { item in
                                    switch kind {
                                    case .auto: item.mode = .auto
                                    case .manual:
                                        if case .manual = item.mode { break }
                                        item.mode = .manual(target: .center)
                                    case .followMouse: item.mode = .followMouse
                                    }
                                }
                            }
                        }
                    }

                    KairoSlider(
                        "Zoom Scale",
                        value: Binding(
                            get: { zoom.scale },
                            set: { v in mutateZoom(coalesce: true) { $0.scale = v } }
                        ),
                        in: 1.2...5.0,
                        defaultValue: 2.0,
                        format: { String(format: "%.2f×", $0) }
                    )

                    KairoSlider(
                        "Snap to Edges",
                        value: Binding(
                            get: { zoom.snapEdges },
                            set: { v in mutateZoom(coalesce: true) { $0.snapEdges = v } }
                        ),
                        in: 0...1.0,
                        defaultValue: 0.25,
                        format: { "\(Int(($0 * 100).rounded()))%" }
                    )

                    KairoToggleRow(
                        "Instant Cut",
                        subtitle: "Jump straight to the zoom without spring easing",
                        isOn: Binding(
                            get: { zoom.instant },
                            set: { v in mutateZoom { $0.instant = v } }
                        )
                    )

                    KairoToggleRow(
                        "Disable Zoom",
                        isOn: Binding(
                            get: { zoom.disabled },
                            set: { v in mutateZoom { $0.disabled = v } }
                        )
                    )
                }

                if case .manual(let target) = zoom.mode {
                    KairoInspectorSection("Manual Target") {
                        Text("Click or drag anywhere on the preview canvas to aim this zoom.")
                            .font(TypographyTokens.caption)
                            .foregroundStyle(ColorTokens.contentSecondary)

                        KairoSlider(
                            "Target X",
                            value: Binding(
                                get: { target.x },
                                set: { x in mutateZoom(coalesce: true) { $0.mode = .manual(target: KairoVec2(x: x, y: target.y)) } }
                            ),
                            in: 0...1,
                            defaultValue: 0.5,
                            format: { "\(Int(($0 * 100).rounded()))%" }
                        )

                        KairoSlider(
                            "Target Y",
                            value: Binding(
                                get: { target.y },
                                set: { y in mutateZoom(coalesce: true) { $0.mode = .manual(target: KairoVec2(x: target.x, y: y)) } }
                            ),
                            in: 0...1,
                            defaultValue: 0.5,
                            format: { "\(Int(($0 * 100).rounded()))%" }
                        )
                    }
                }
            }
        }
    }

    private func mutateZoom(coalesce: Bool = false, _ transform: (inout KairoZoom) -> Void) {
        model.mutateProject(coalesce: coalesce, rebuildAudio: false) { draft in
            guard let idx = draft.timeline.zooms.firstIndex(where: { $0.id == zoomID }) else { return }
            transform(&draft.timeline.zooms[idx])
        }
    }
}
