import SwiftUI
import KairoDesignSystem
import KairoKit

/// Keyboard shortcut badge overlay inspector.
public struct ShortcutsSidebarView: View {
    private let model: EditorModel

    public init(model: EditorModel) {
        self.model = model
    }

    private var shortcuts: KairoShortcutStyle { model.project.style.shortcuts }

    public var body: some View {
        VStack(alignment: .leading, spacing: SpacingTokens.md) {
            KairoInspectorSection("Keystroke Overlays") {
                KairoToggleRow(
                    "Show Shortcuts",
                    subtitle: model.recording.keyCount > 0
                        ? "\(model.recording.keyCount) recorded key events"
                        : "No keystrokes recorded in this project",
                    isOn: Binding(
                        get: { shortcuts.show },
                        set: { v in model.mutateProject(rebuildAudio: false) { $0.style.shortcuts.show = v } }
                    )
                )

                KairoToggleRow(
                    "Include Single Keys",
                    subtitle: "Display non-modifier keys alongside hotkeys",
                    isOn: Binding(
                        get: { shortcuts.singleKeys },
                        set: { v in model.mutateProject(rebuildAudio: false) { $0.style.shortcuts.singleKeys = v } }
                    )
                )

                KairoSlider(
                    "Badge Size",
                    value: Binding(
                        get: { shortcuts.size },
                        set: { v in model.mutateProject(coalesce: true, rebuildAudio: false) { $0.style.shortcuts.size = v } }
                    ),
                    in: 0.6...2.0,
                    defaultValue: 1.0,
                    format: { String(format: "%.2f×", $0) }
                )
            }
        }
    }
}
