import SwiftUI
import KairoDesignSystem
import KairoKit

/// Motion, Camera Spring, Motion Blur, Auto-Zoom regeneration, and Typing Speed-Up inspector.
public struct MotionSidebarView: View {
    private let model: EditorModel

    public init(model: EditorModel) {
        self.model = model
    }

    private var style: KairoStyle { model.project.style }

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            screenSpringSection
            motionBlurSection
            autoZoomAndTypingSection
        }
    }

    private var screenSpringSection: some View {
        KairoInspectorSection("Screen Camera Spring") {
            let spring = style.screenSpring
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3), spacing: SpacingTokens.sm) {
                KairoCurveChip(
                    "Focused",
                    samples: Self.screenFocusedSamples,
                    ratio: .square,
                    titlePlacement: .outside,
                    isSelected: spring == .screenFocused
                ) {
                    model.mutateProject(rebuildAudio: false) { $0.style.screenSpring = .screenFocused }
                }
                KairoCurveChip(
                    "Smooth",
                    samples: Self.screenSmoothSamples,
                    ratio: .square,
                    titlePlacement: .outside,
                    isSelected: spring == .screenSmooth
                ) {
                    model.mutateProject(rebuildAudio: false) { $0.style.screenSpring = .screenSmooth }
                }
                KairoCurveChip(
                    "Instant",
                    samples: Self.instantCurveSamples,
                    ratio: .square,
                    titlePlacement: .outside,
                    isSelected: spring.isInstant
                ) {
                    model.mutateProject(rebuildAudio: false) { $0.style.screenSpring = .instant }
                }
            }

            SpringCurvePreviewView(config: spring)

            if !spring.isInstant {
                KairoSlider(
                    "Stiffness",
                    value: Binding(
                        get: { spring.stiffness },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.screenSpring.stiffness = v } }
                    ),
                    in: 60...600,
                    defaultValue: 200,
                    format: { "\(Int($0.rounded()))" }
                )

                KairoSlider(
                    "Damping",
                    value: Binding(
                        get: { spring.damping },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.screenSpring.damping = v } }
                    ),
                    in: 10...120,
                    defaultValue: 40,
                    format: { "\(Int($0.rounded()))" }
                )

                KairoSlider(
                    "Mass",
                    value: Binding(
                        get: { spring.mass },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.screenSpring.mass = v } }
                    ),
                    in: 0.3...6.0,
                    defaultValue: 2.25,
                    format: { String(format: "%.2f", $0) }
                )
            }
        }
    }

    private var motionBlurSection: some View {
        KairoInspectorSection("Motion Blur") {
            KairoSlider(
                "Overall Amount",
                value: Binding(
                    get: { style.motionBlur.amount },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.motionBlur.amount = v } }
                ),
                in: 0...2.0,
                defaultValue: 1.0,
                format: { "\(Int(($0 * 100).rounded()))%" }
            )

            KairoSlider(
                "Cursor Blur",
                value: Binding(
                    get: { style.motionBlur.cursor },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.motionBlur.cursor = v } }
                ),
                in: 0...2.0,
                defaultValue: 1.0,
                format: { "\(Int(($0 * 100).rounded()))%" }
            )

            KairoSlider(
                "Screen Pan Blur",
                value: Binding(
                    get: { style.motionBlur.screenMove },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.motionBlur.screenMove = v } }
                ),
                in: 0...2.0,
                defaultValue: 1.0,
                format: { "\(Int(($0 * 100).rounded()))%" }
            )

            KairoSlider(
                "Screen Zoom Blur",
                value: Binding(
                    get: { style.motionBlur.screenZoom },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.motionBlur.screenZoom = v } }
                ),
                in: 0...2.0,
                defaultValue: 1.0,
                format: { "\(Int(($0 * 100).rounded()))%" }
            )
        }
    }

    private var autoZoomAndTypingSection: some View {
        KairoInspectorSection("Smart Automation") {
            KairoSlider(
                "Default Auto-Zoom",
                value: Binding(
                    get: { style.defaultZoom },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.defaultZoom = v } }
                ),
                in: 1.2...4.0,
                defaultValue: 2.0,
                format: { String(format: "%.1f×", $0) }
            )

            KairoButton("Regenerate Auto-Zooms", icon: .wandSparkles, variant: .secondary, size: .compact) {
                model.regenerateAutoZooms()
            }

            if !model.typingRanges.isEmpty {
                VStack(alignment: .leading, spacing: SpacingTokens.xs) {
                    Text("\(model.typingRanges.count) typing burst\(model.typingRanges.count == 1 ? "" : "s") detected")
                        .font(TypographyTokens.caption)
                        .foregroundStyle(ColorTokens.contentSecondary)

                    HStack(spacing: SpacingTokens.xs) {
                        ForEach([2.0, 3.0, 4.0], id: \.self) { speed in
                            KairoChoiceChip("Speed \(Int(speed))×", isSelected: false) {
                                model.speedUpTyping(speed: speed)
                            }
                        }
                    }
                }
            }
        }
    }

    private static let screenFocusedSamples = KairoSpringConfig.screenFocused.sampleStepResponse(samples: 36, durationMs: 900)
    private static let screenSmoothSamples = KairoSpringConfig.screenSmooth.sampleStepResponse(samples: 36, durationMs: 900)
    private static let instantCurveSamples: [Double] = [0.0, 0.0, 1.0, 1.0]
}
