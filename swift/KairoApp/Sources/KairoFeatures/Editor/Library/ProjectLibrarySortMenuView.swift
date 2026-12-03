import SwiftUI
import KairoDesignSystem

/// Compact sort-order dropdown styled as a secondary `KairoButton` for the Library title bar.
public struct ProjectLibrarySortMenuView: View {
    @Binding private var sortOrder: ProjectLibrarySortOrder

    public init(sortOrder: Binding<ProjectLibrarySortOrder>) {
        self._sortOrder = sortOrder
    }

    public var body: some View {
        Menu {
            Picker("Sort Recordings", selection: $sortOrder) {
                ForEach(ProjectLibrarySortOrder.allCases, id: \.self) { order in
                    Text(order.label).tag(order)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            HStack(spacing: SpacingTokens.Control.iconGap) {
                KairoIconView(.arrowUpDown, size: KairoButtonSize.compact.iconSize)
                Text(sortOrder.label)
                    .lineLimit(1)
                KairoIconView(.chevronDown, size: LayoutTokens.HintPill.chevronSize)
            }
        }
        .menuStyle(.button)
        .buttonStyle(KairoButtonStyle(variant: .secondary, size: .compact))
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel("Sort Recordings: \(sortOrder.label)")
        .kairoTooltip("Sort recordings")
    }
}
