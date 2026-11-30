import SwiftUI

/// Multi-option segmented tab control whose outer container height matches `LayoutTokens.Controls`,
/// with inner tab items filling the available height and using concentric radii.
public struct KairoSegmentedTabs<Value: Hashable & Sendable>: View {
    @Binding private var selection: Value
    private let options: [KairoSegmentOption<Value>]
    private let size: KairoButtonSize
    private let onReselect: ((Value) -> Void)?

    @Namespace private var indicatorNamespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.kairoIsTranslucent) private var isTranslucent

    public init(
        selection: Binding<Value>,
        options: [KairoSegmentOption<Value>],
        size: KairoButtonSize = .regular,
        onReselect: ((Value) -> Void)? = nil
    ) {
        self._selection = selection
        self.options = options
        self.size = size
        self.onReselect = onReselect
    }

    public var body: some View {
        HStack(spacing: LayoutTokens.SegmentedTabs.itemSpacing) {
            ForEach(options) { option in
                KairoSegmentButton(
                    option: option,
                    isSelected: selection == option.value,
                    size: size,
                    namespace: indicatorNamespace
                ) {
                    select(option.value)
                }
            }
        }
        .padding(LayoutTokens.SegmentedTabs.containerInset)
        .frame(height: size.height)
        .background(ColorTokens.secondary)
        .clipShape(.rect(cornerRadius: LayoutTokens.SegmentedTabs.containerRadius, style: .continuous))
        .accessibilityElement(children: .contain)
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

#if DEBUG
#Preview("KairoSegmentedTabs") {
    @Previewable @State var mode = "display"

    KairoSegmentedTabs(
        selection: $mode,
        options: [
            KairoSegmentOption(value: "display", title: "Full Screen", icon: .fullscreen),
            KairoSegmentOption(value: "window", title: "Window", icon: .appWindowMac),
            KairoSegmentOption(value: "area", title: "Area", icon: .crop),
        ]
    )
    .padding(SpacingTokens.xl)
    .background(ColorTokens.primary)
}
#endif
