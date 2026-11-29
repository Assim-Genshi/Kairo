import SwiftUI

/// Multi-option segmented tab control for switching between mutually exclusive modes
/// (e.g. Full Screen, Window, Selected Area).
public struct KairoSegmentedTabs<Value: Hashable & Sendable>: View {
    @Binding private var selection: Value
    private let options: [KairoSegmentOption<Value>]
    private let size: KairoButtonSize

    @Namespace private var indicatorNamespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        selection: Binding<Value>,
        options: [KairoSegmentOption<Value>],
        size: KairoButtonSize = .regular
    ) {
        self._selection = selection
        self.options = options
        self.size = size
    }

    public var body: some View {
        HStack(spacing: SpacingTokens.segmentSpacing) {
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
        .padding(SpacingTokens.segmentInset)
        .background(ColorTokens.secondary)
        .clipShape(.rect(cornerRadius: RadiusTokens.segmentContainer))
        .overlay {
            RoundedRectangle(cornerRadius: RadiusTokens.segmentContainer)
                .strokeBorder(ColorTokens.borderSubtle, lineWidth: SizeTokens.borderWidth)
        }
        .accessibilityElement(children: .contain)
    }

    private func select(_ value: Value) {
        guard selection != value else { return }
        if reduceMotion {
            selection = value
        } else {
            withAnimation(MotionTokens.interactiveSpring) {
                selection = value
            }
        }
    }
}

#Preview("KairoSegmentedTabs") {
    @Previewable @State var mode = "display"

    KairoSegmentedTabs(
        selection: $mode,
        options: [
            KairoSegmentOption(value: "display", title: "Display", icon: .fullscreen),
            KairoSegmentOption(value: "window", title: "Window", icon: .appWindowMac),
            KairoSegmentOption(value: "area", title: "Area", icon: .crop),
        ]
    )
    .padding(SpacingTokens.xl)
    .background(ColorTokens.primary)
}
