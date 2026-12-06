import SwiftUI

/// Multi-option segmented tab control supporting `.contained` (recessed `ColorTokens.secondary`
/// track with concentric radii) and `.bare` (no container background or padding) variants,
/// across both `.horizontal` and `.vertical` orientations.
public struct KairoSegmentedTabs<Value: Hashable & Sendable>: View {
    @Binding private var selection: Value
    private let options: [KairoSegmentOption<Value>]
    private let size: KairoButtonSize
    private let variant: KairoSegmentedTabsVariant
    private let axis: KairoSegmentedTabsAxis
    private let isSelectionActive: Bool
    private let onReselect: ((Value) -> Void)?

    @Namespace private var indicatorNamespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.kairoIsTranslucent) private var isTranslucent

    public init(
        selection: Binding<Value>,
        options: [KairoSegmentOption<Value>],
        size: KairoButtonSize = .regular,
        variant: KairoSegmentedTabsVariant = .contained,
        axis: KairoSegmentedTabsAxis = .horizontal,
        isSelectionActive: Bool = true,
        onReselect: ((Value) -> Void)? = nil
    ) {
        self._selection = selection
        self.options = options
        self.size = size
        self.variant = variant
        self.axis = axis
        self.isSelectionActive = isSelectionActive
        self.onReselect = onReselect
    }

    public var body: some View {
        tabStack
            .modifier(SegmentedTabsContainerModifier(
                variant: variant,
                axis: axis,
                height: size.height
            ))
            .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private var tabStack: some View {
        switch axis {
        case .horizontal:
            HStack(spacing: LayoutTokens.SegmentedTabs.itemSpacing) {
                tabButtons
            }
        case .vertical:
            VStack(spacing: LayoutTokens.SegmentedTabs.verticalItemSpacing) {
                tabButtons
            }
        }
    }

    private var tabButtons: some View {
        ForEach(options) { option in
            KairoSegmentButton(
                option: option,
                isSelected: isSelectionActive && selection == option.value,
                size: size,
                variant: variant,
                axis: axis,
                namespace: indicatorNamespace
            ) {
                select(option.value)
            }
        }
    }

    private func select(_ value: Value) {
        if selection == value {
            onReselect?(value)
            return
        }
        if reduceMotion {
            selection = value
        } else {
            withAnimation(AnimationTokens.tabSelection) {
                selection = value
            }
        }
    }
}

private struct SegmentedTabsContainerModifier: ViewModifier {
    let variant: KairoSegmentedTabsVariant
    let axis: KairoSegmentedTabsAxis
    let height: CGFloat

    func body(content: Content) -> some View {
        switch (variant, axis) {
        case (.contained, .horizontal):
            content
                .padding(LayoutTokens.SegmentedTabs.containerInset)
                .frame(height: height)
                .background(ColorTokens.secondary)
                .clipShape(.rect(cornerRadius: LayoutTokens.SegmentedTabs.containerRadius, style: .continuous))
        case (.contained, .vertical):
            content
                .padding(LayoutTokens.SegmentedTabs.containerInset)
                .background(ColorTokens.secondary)
                .clipShape(.rect(cornerRadius: LayoutTokens.SegmentedTabs.containerRadius, style: .continuous))
        case (.bare, .horizontal):
            content
                .frame(height: height)
        case (.bare, .vertical):
            content
        }
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoSegmentedTabs") {
    @Previewable @State var mode = "display"
    @Previewable @State var tab = "canvas"

    VStack(spacing: SpacingTokens.xl) {
        KairoSegmentedTabs(
            selection: $mode,
            options: [
                KairoSegmentOption(value: "display", title: "Full Screen", icon: .fullscreen),
                KairoSegmentOption(value: "window", title: "Window", icon: .appWindowMac),
                KairoSegmentOption(value: "area", title: "Area", icon: .crop),
            ]
        )

        KairoSegmentedTabs(
            selection: $mode,
            options: [
                KairoSegmentOption(value: "display", title: "Full Screen", icon: .fullscreen),
                KairoSegmentOption(value: "window", title: "Window", icon: .appWindowMac),
                KairoSegmentOption(value: "area", title: "Area", icon: .crop),
            ],
            variant: .bare
        )

        KairoSegmentedTabs(
            selection: $tab,
            options: [
                KairoSegmentOption(value: "canvas", title: "Canvas", icon: .image),
                KairoSegmentOption(value: "cursor", title: "Cursor", icon: .pointer),
                KairoSegmentOption(value: "camera", title: "Camera", icon: .camera),
                KairoSegmentOption(value: "audio", title: "Audio", icon: .music),
            ],
            variant: .bare,
            axis: .vertical
        )
        .frame(width: LayoutTokens.Editor.sidebarRailWidth - (SpacingTokens.xs * 2))
    }
    .padding(SpacingTokens.xl)
    .background(ColorTokens.sidebarColor)
}
#endif
