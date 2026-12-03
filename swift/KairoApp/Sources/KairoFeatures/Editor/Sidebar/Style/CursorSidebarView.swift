import SwiftUI
import KairoDesignSystem
import KairoKit

/// Visual Cursor inspector: visibility, scale, skin, spring smoothing + curve preview,
/// tilt/rotation, idle/loop/freeze timing, click effects, and click sounds.
public struct CursorSidebarView: View {
    private let model: EditorModel

    public init(model: EditorModel) {
        self.model = model
    }

    private var cursor: KairoCursorStyle { model.project.style.cursor }
    private var audio: KairoAudioStyle { model.project.style.audio }

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            appearanceSection
            smoothingSection
            motionAndTimingSection
            clicksSection
        }
    }

    private var appearanceSection: some View {
        KairoInspectorSection("Cursor Appearance") {
            KairoToggleRow(
                "Hide Cursor",
                isOn: Binding(
                    get: { cursor.hide },
                    set: { v in model.mutateProject(rebuildAudio: false) { $0.style.cursor.hide = v } }
                )
            )

            KairoSlider(
                "Size",
                value: Binding(
                    get: { cursor.size },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.cursor.size = v } }
                ),
                in: 0.5...4.0,
                defaultValue: 1.5,
                format: { String(format: "%.2f×", $0) }
            )

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3), spacing: SpacingTokens.sm) {
                ForEach(KairoCursorSkin.allCases, id: \.self) { skin in
                    KairoImageChip(
                        skin.label,
                        assetName: "cursor-\(skin.rawValue)",
                        assetFolder: "Cursor",
                        fallbackIcon: iconForCursorSkin(skin),
                        ratio: .square,
                        titlePlacement: .outside,
                        isSelected: cursor.skin == skin
                    ) {
                        model.mutateProject(rebuildAudio: false) { $0.style.cursor.skin = skin }
                    }
                }
            }
        }
    }

    private var smoothingSection: some View {
        KairoInspectorSection("Cursor Smoothing") {
            let activeSpring = cursor.smoothing
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 4), spacing: SpacingTokens.sm) {
                KairoCurveChip(
                    "Raw",
                    samples: Self.instantCurveSamples,
                    ratio: .square,
                    titlePlacement: .outside,
                    isSelected: activeSpring == nil
                ) {
                    model.mutateProject(rebuildAudio: false) { $0.style.cursor.smoothing = nil }
                }
                KairoCurveChip(
                    "Smooth",
                    samples: Self.cursorSmoothSamples,
                    ratio: .square,
                    titlePlacement: .outside,
                    isSelected: activeSpring == .cursorSmooth
                ) {
                    model.mutateProject(rebuildAudio: false) { $0.style.cursor.smoothing = .cursorSmooth }
                }
                KairoCurveChip(
                    "Medium",
                    samples: Self.cursorMediumSamples,
                    ratio: .square,
                    titlePlacement: .outside,
                    isSelected: activeSpring == .cursorMedium
                ) {
                    model.mutateProject(rebuildAudio: false) { $0.style.cursor.smoothing = .cursorMedium }
                }
                KairoCurveChip(
                    "Rapid",
                    samples: Self.cursorRapidSamples,
                    ratio: .square,
                    titlePlacement: .outside,
                    isSelected: activeSpring == .cursorRapid
                ) {
                    model.mutateProject(rebuildAudio: false) { $0.style.cursor.smoothing = .cursorRapid }
                }
            }

            if let spring = activeSpring {
                SpringCurvePreviewView(config: spring)

                KairoSlider(
                    "Stiffness",
                    value: Binding(
                        get: { spring.stiffness },
                        set: { v in
                            model.mutateProject(coalesce: true, rebuildAudio: false) {
                                var next = $0.style.cursor.smoothing ?? .cursorSmooth
                                next.stiffness = v
                                $0.style.cursor.smoothing = next
                            }
                        }
                    ),
                    in: 80...1200,
                    defaultValue: 470,
                    format: { "\(Int($0.rounded()))" }
                )

                KairoSlider(
                    "Damping",
                    value: Binding(
                        get: { spring.damping },
                        set: { v in
                            model.mutateProject(coalesce: true, rebuildAudio: false) {
                                var next = $0.style.cursor.smoothing ?? .cursorSmooth
                                next.damping = v
                                $0.style.cursor.smoothing = next
                            }
                        }
                    ),
                    in: 10...140,
                    defaultValue: 70,
                    format: { "\(Int($0.rounded()))" }
                )

                KairoSlider(
                    "Mass",
                    value: Binding(
                        get: { spring.mass },
                        set: { v in
                            model.mutateProject(coalesce: true, rebuildAudio: false) {
                                var next = $0.style.cursor.smoothing ?? .cursorSmooth
                                next.mass = v
                                $0.style.cursor.smoothing = next
                            }
                        }
                    ),
                    in: 0.2...6.0,
                    defaultValue: 3.0,
                    format: { String(format: "%.1f", $0) }
                )
            }
        }
    }

    private var motionAndTimingSection: some View {
        KairoInspectorSection("Motion & Behavior") {
            KairoSlider(
                "Movement Tilt",
                value: Binding(
                    get: { cursor.tilt },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.cursor.tilt = v } }
                ),
                in: 0...1.5,
                defaultValue: 0.5,
                format: { "\(Int(($0 * 100).rounded()))%" }
            )

            KairoSlider(
                "Base Rotation",
                value: Binding(
                    get: { cursor.baseRotation },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.cursor.baseRotation = v } }
                ),
                in: -45...45,
                defaultValue: 0,
                format: { "\(Int($0.rounded()))°" }
            )

            KairoSlider(
                "Click Snap",
                value: Binding(
                    get: { cursor.clickSnapMs },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.cursor.clickSnapMs = v } }
                ),
                in: 0...1000,
                defaultValue: 500,
                format: { "\(Int($0.rounded())) ms" }
            )

            KairoToggleRow(
                "Hide When Idle",
                isOn: Binding(
                    get: { cursor.hideIdleMs != nil },
                    set: { on in
                        model.mutateProject(rebuildAudio: false) {
                            $0.style.cursor.hideIdleMs = on ? 2500.0 : nil
                        }
                    }
                )
            )

            if let idleMs = cursor.hideIdleMs {
                KairoSlider(
                    "Idle Delay",
                    value: Binding(
                        get: { idleMs },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.cursor.hideIdleMs = v } }
                    ),
                    in: 500...8000,
                    defaultValue: 2500,
                    format: { String(format: "%.1fs", $0 / 1000.0) }
                )
            }

            KairoToggleRow(
                "Seamless Loop Return",
                isOn: Binding(
                    get: { cursor.loopMs != nil },
                    set: { on in
                        model.mutateProject(rebuildAudio: false) {
                            $0.style.cursor.loopMs = on ? 700.0 : nil
                        }
                    }
                )
            )

            if let loopMs = cursor.loopMs {
                KairoSlider(
                    "Loop Glide",
                    value: Binding(
                        get: { loopMs },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.cursor.loopMs = v } }
                    ),
                    in: 200...2500,
                    defaultValue: 700,
                    format: { "\(Int($0.rounded())) ms" }
                )
            }

            KairoSlider(
                "Freeze End",
                value: Binding(
                    get: { cursor.freezeMs },
                    set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.cursor.freezeMs = v } }
                ),
                in: 0...2500,
                defaultValue: 0,
                format: { "\(Int($0.rounded())) ms" }
            )
        }
    }

    private var clicksSection: some View {
        KairoInspectorSection("Clicks") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: SpacingTokens.xs), count: 3), spacing: SpacingTokens.sm) {
                ForEach(KairoClickEffect.Kind.allCases, id: \.self) { kind in
                    KairoImageChip(
                        kind.label,
                        assetName: "click-\(kind.rawValue)",
                        assetFolder: "Clicks",
                        fallbackIcon: iconForClickEffect(kind),
                        ratio: .square,
                        titlePlacement: .outside,
                        isSelected: cursor.clickEffect.kind == kind
                    ) {
                        model.mutateProject(rebuildAudio: false) { draft in
                            switch kind {
                            case .none: draft.style.cursor.clickEffect = .none
                            case .circle: draft.style.cursor.clickEffect = .circle
                            case .ripple: draft.style.cursor.clickEffect = .ripple(strength: 1.0)
                            }
                        }
                    }
                }
            }

            if case .ripple(let strength) = cursor.clickEffect {
                KairoSlider(
                    "Ripple Strength",
                    value: Binding(
                        get: { strength },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.cursor.clickEffect = .ripple(strength: v) } }
                    ),
                    in: 0.2...2.5,
                    defaultValue: 1.0,
                    format: { String(format: "%.1f×", $0) }
                )
            }

            KairoToggleRow(
                "Click Sounds",
                isOn: Binding(
                    get: { audio.clickSounds },
                    set: { v in model.mutateProject(rebuildAudio: true) { $0.style.audio.clickSounds = v } }
                )
            )

            if audio.clickSounds {
                KairoSlider(
                    "Click Volume",
                    value: Binding(
                        get: { audio.clickVolume },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.audio.clickVolume = v } }
                    ),
                    in: 0...1,
                    defaultValue: 0.25,
                    format: { "\(Int(($0 * 100).rounded()))%" },
                    onEditingChanged: { editing in
                        if !editing { model.flushAudioRebuild() }
                    }
                )
            }
        }
    }

    private static let instantCurveSamples: [Double] = [0.0, 0.0, 1.0, 1.0]
    private static let cursorSmoothSamples = KairoSpringConfig.cursorSmooth.sampleStepResponse(samples: 36, durationMs: 900)
    private static let cursorMediumSamples = KairoSpringConfig.cursorMedium.sampleStepResponse(samples: 36, durationMs: 900)
    private static let cursorRapidSamples = KairoSpringConfig.cursorRapid.sampleStepResponse(samples: 36, durationMs: 900)

    private func iconForCursorSkin(_ skin: KairoCursorSkin) -> KairoIcon {
        switch skin {
        case .system: return .pointer
        case .vector: return .mousePointerClick
        case .touch: return .circleDot
        }
    }

    private func iconForClickEffect(_ kind: KairoClickEffect.Kind) -> KairoIcon {
        switch kind {
        case .none: return .ban
        case .circle: return .circle
        case .ripple: return .target
        }
    }
}
