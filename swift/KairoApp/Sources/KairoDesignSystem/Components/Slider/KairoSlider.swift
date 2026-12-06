import SwiftUI

/// Tokenized inspector slider with a `ColorTokens.secondary` outer container, a `ColorTokens.primary`
/// solid-styled inner bar (`SolidStyleTokens`), a 4pt pill handle at the end of the bar,
/// formatted readout, double-click default reset, and drag-lifecycle callbacks.
public struct KairoSlider: View {
    private let title: String
    @Binding private var value: Double
    private let range: ClosedRange<Double>
    private let step: Double?
    private let defaultValue: Double?
    private let size: KairoButtonSize
    private let showsHeader: Bool
    private let valueText: String
    private let onEditingChanged: ((Bool) -> Void)?

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDragging = false
    @State private var isHovered = false

    public init(
        _ title: String,
        value: Binding<Double>,
        in range: ClosedRange<Double>,
        step: Double? = nil,
        defaultValue: Double? = nil,
        size: KairoButtonSize = .compact,
        showsHeader: Bool = true,
        format: (Double) -> String,
        onEditingChanged: ((Bool) -> Void)? = nil
    ) {
        self.title = title
        self._value = value
        self.range = range
        self.step = step
        self.defaultValue = defaultValue
        self.size = size
        self.showsHeader = showsHeader
        self.valueText = format(value.wrappedValue)
        self.onEditingChanged = onEditingChanged
    }

    private var normalizedFraction: CGFloat {
        let span = range.upperBound - range.lowerBound
        guard span > 0 else { return 0 }
        let clamped = min(max(value, range.lowerBound), range.upperBound)
        return CGFloat((clamped - range.lowerBound) / span)
    }

    public var body: some View {
        let innerHeight = LayoutTokens.Controls.embeddedItemHeight(for: size.height)
        let handleHeight = max(LayoutTokens.HandlePill.width, innerHeight - (LayoutTokens.HandlePill.verticalInset * 2))

        VStack(alignment: .leading, spacing: SpacingTokens.xs) {
            if showsHeader {
                HStack(spacing: SpacingTokens.sm) {
                    Text(title)
                        .font(TypographyTokens.inspectorLabel)
                        .foregroundStyle(ColorTokens.contentPrimary)
                        .lineLimit(1)
                    Spacer(minLength: SpacingTokens.xs)
                    Text(valueText)
                        .font(TypographyTokens.monoSmall)
                        .foregroundStyle(ColorTokens.contentSecondary)
                        .lineLimit(1)
                }
            }

            GeometryReader { proxy in
                let inset = LayoutTokens.Slider.containerInset
                let innerWidth = max(1, proxy.size.width - (inset * 2))
                let minBarWidth = min(innerWidth, innerHeight)
                let travel = max(0, innerWidth - minBarWidth)
                let barWidth = minBarWidth + (travel * normalizedFraction)

                ZStack(alignment: .leading) {
                    ColorTokens.secondary

                    sliderBar(handleHeight: handleHeight)
                        .frame(width: barWidth, height: innerHeight)
                        .padding(inset)
                }
                .frame(height: size.height)
                .clipShape(.rect(cornerRadius: LayoutTokens.Slider.containerRadius, style: .continuous))
                .contentShape(.rect(cornerRadius: LayoutTokens.Slider.containerRadius, style: .continuous))
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { gesture in
                            guard isEnabled else { return }
                            if !isDragging {
                                isDragging = true
                                onEditingChanged?(true)
                            }
                            updateValue(at: gesture.location.x, totalWidth: proxy.size.width, innerHeight: innerHeight)
                        }
                        .onEnded { gesture in
                            guard isEnabled else { return }
                            updateValue(at: gesture.location.x, totalWidth: proxy.size.width, innerHeight: innerHeight)
                            isDragging = false
                            onEditingChanged?(false)
                        }
                )
                .onTapGesture(count: 2) {
                    guard isEnabled, let defaultValue else { return }
                    onEditingChanged?(true)
                    value = defaultValue
                    onEditingChanged?(false)
                }
            }
            .frame(height: size.height)
        }
        .opacity(isEnabled ? 1.0 : OpacityTokens.disabled)
        .onHover { hovering in
            isHovered = hovering
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(valueText)
        .accessibilityAdjustableAction { direction in
            let increment = step ?? ((range.upperBound - range.lowerBound) / 20.0)
            onEditingChanged?(true)
            switch direction {
            case .increment:
                value = min(range.upperBound, value + increment)
            case .decrement:
                value = max(range.lowerBound, value - increment)
            @unknown default:
                break
            }
            onEditingChanged?(false)
        }
    }

    private func sliderBar(handleHeight: CGFloat) -> some View {
        ZStack(alignment: .trailing) {
            RoundedRectangle(cornerRadius: LayoutTokens.Slider.barRadius, style: .continuous)
                .fill(ColorTokens.primary)
                .kairoDepthShade(cornerRadius: LayoutTokens.Slider.barRadius)
                .kairoReflectionBorder(cornerRadius: LayoutTokens.Slider.barRadius)

            KairoHandlePill(
                height: handleHeight,
                isActive: true,
                isHighlighted: isDragging || isHovered,
                isPressed: isDragging
            )
            .padding(.trailing, LayoutTokens.Slider.handleTrailingInset)
        }
        .shadow(
            color: ColorTokens.shadowControl,
            radius: ShadowTokens.controlBlur,
            y: ShadowTokens.controlOffsetY
        )
    }

    private func updateValue(at x: CGFloat, totalWidth: CGFloat, innerHeight: CGFloat) {
        let inset = LayoutTokens.Slider.containerInset
        let innerWidth = max(1, totalWidth - (inset * 2))
        let minBarWidth = min(innerWidth, innerHeight)
        let travel = max(1, innerWidth - minBarWidth)
        let handleOffsetFromBarEnd = LayoutTokens.Slider.handleTrailingInset + (LayoutTokens.Slider.handleWidth * 0.5)
        let minHandleX = inset + minBarWidth - handleOffsetFromBarEnd
        let fraction = min(max((x - minHandleX) / travel, 0), 1)
        var raw = range.lowerBound + Double(fraction) * (range.upperBound - range.lowerBound)
        if let step, step > 0 {
            raw = (raw / step).rounded() * step
        }
        value = min(max(raw, range.lowerBound), range.upperBound)
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoSlider") {
    @Previewable @State var padding = 18.0
    @Previewable @State var blur = 100.0

    VStack(spacing: SpacingTokens.Stack.regular) {
        KairoSlider(
            "Padding",
            value: $padding,
            in: 0...30,
            defaultValue: 10,
            format: { String(format: "%.0f%%", $0) }
        )
        KairoSlider(
            "Full",
            value: $blur,
            in: 0...100,
            size: .regular,
            format: { String(format: "%.0f%%", $0) }
        )
    }
    .padding(SpacingTokens.xl)
    .frame(width: LayoutTokens.Editor.sidebarContentWidth)
    .background(ColorTokens.editorCardSurface)
}
#endif
