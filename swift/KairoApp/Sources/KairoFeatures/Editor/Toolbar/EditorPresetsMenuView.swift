import SwiftUI
import KairoDesignSystem

/// Compact presets dropdown and save popover living in the Editor's custom title bar.
public struct EditorPresetsMenuView: View {
    private let model: EditorModel

    @State private var showSavePopover = false
    @State private var presetNameDraft = ""

    public init(model: EditorModel) {
        self.model = model
    }

    public var body: some View {
        Menu {
            if model.presets.isEmpty {
                Text("No saved presets yet")
            } else {
                ForEach(model.presets, id: \.name) { preset in
                    Menu(preset.isDefault ? "\(preset.name) (Default)" : preset.name) {
                        Button("Apply Preset") {
                            model.applyPreset(named: preset.name)
                        }
                        if preset.isDefault {
                            Button("Clear Default") {
                                model.setDefaultPreset(named: nil)
                            }
                        } else {
                            Button("Set as Default for New Recordings") {
                                model.setDefaultPreset(named: preset.name)
                            }
                        }
                        Divider()
                        Button("Delete Preset", role: .destructive) {
                            model.deletePreset(named: preset.name)
                        }
                    }
                }
            }

            Divider()

            Button("Save Current Style as Preset…") {
                presetNameDraft = ""
                showSavePopover = true
            }
        } label: {
            HStack(spacing: SpacingTokens.Control.iconGap) {
                KairoIconView(.bookmark, size: KairoButtonSize.compact.iconSize)
                Text("Presets")
                    .lineLimit(1)
                KairoIconView(.chevronDown, size: LayoutTokens.HintPill.chevronSize)
            }
        }
        .menuStyle(.button)
        .buttonStyle(KairoButtonStyle(variant: .secondary, size: .compact))
        .menuIndicator(.hidden)
        .fixedSize()
        .kairoTooltip("Style presets")
        .popover(isPresented: $showSavePopover, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: SpacingTokens.sm) {
                Text("Save Style Preset")
                    .font(TypographyTokens.sectionTitle)
                    .foregroundStyle(ColorTokens.contentPrimary)

                TextField("Preset name", text: $presetNameDraft)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 220)
                    .onSubmit {
                        commitSave()
                    }

                HStack {
                    Spacer()
                    KairoButton("Cancel", variant: .secondary, size: .compact) {
                        showSavePopover = false
                    }
                    KairoButton("Save", icon: .save, variant: .primary, size: .compact) {
                        commitSave()
                    }
                    .disabled(presetNameDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding(SpacingTokens.md)
        }
    }

    private func commitSave() {
        let trimmed = presetNameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        model.saveCurrentAsPreset(named: trimmed)
        showSavePopover = false
    }
}
