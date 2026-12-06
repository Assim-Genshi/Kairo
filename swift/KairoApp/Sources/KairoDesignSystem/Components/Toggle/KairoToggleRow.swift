import SwiftUI

/// Labeled inspector row pairing a descriptive label with a Kairo-styled sliding handle toggle.
/// Uses `LayoutTokens.Controls` sizing, `ColorTokens.secondary` outer container with
/// `LayoutTokens.Toggle.containerInset`, a `ColorTokens.primary` sliding handle styled with
/// `SolidStyleTokens`, and `KairoHandlePill` inside the handle.
public struct KairoToggleRow: View {
    private let title: String
    private let subtitle: String?
    @Binding private var isOn: Bool
    private let size: KairoButtonSize

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        _ title: String,
        subtitle: String? = nil,
        isOn: Binding<Bool>,
        size: KairoButtonSize = .compact
    ) {
        self.title = title
        self.subtitle = subtitle
        self._isOn = isOn
        self.size = size
    }

    public var body: some View {
        Button {
            if reduceMotion {
                isOn.toggle()
            } else {
                withAnimation(AnimationTokens.tabSelection) {
                    isOn.toggle()
                }
            }
        } label: {
            HStack(spacing: SpacingTokens.sm) {
                VStack(alignment: .leading, spacing: SpacingTokens.xxs) {
                    Text(title)
                        .font(TypographyTokens.inspectorLabel)
                        .foregroundStyle(ColorTokens.contentPrimary)
                        .lineLimit(1)
                    if let subtitle {
                        Text(subtitle)
                            .font(TypographyTokens.caption)
                            .foregroundStyle(ColorTokens.contentDimmed)
                            .lineLimit(2)
                    }
                }

                Spacer(minLength: SpacingTokens.sm)
            }
        }
        .buttonStyle(KairoToggleRowButtonStyle(isOn: isOn, size: size))
        .accessibilityLabel(title)
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

private struct KairoToggleRowButtonStyle: ButtonStyle {
    let isOn: Bool
    let size: KairoButtonSize

    @Environment(\.isEnabled) private var isEnabled
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        let innerHeight = LayoutTokens.Controls.embeddedItemHeight(for: size.height)
        let trackWidth = LayoutTokens.Toggle.trackWidth(for: size.height)
        let pillHeight = max(LayoutTokens.HandlePill.width, innerHeight - (LayoutTokens.HandlePill.verticalInset * 2))

        HStack(spacing: SpacingTokens.sm) {
            configuration.label

            ZStack(alignment: isOn ? .trailing : .leading) {
                RoundedRectangle(cornerRadius: LayoutTokens.Toggle.handleRadius, style: .continuous)
                    .fill(ColorTokens.primary)
                    .kairoDepthShade(cornerRadius: LayoutTokens.Toggle.handleRadius)
                    .kairoReflectionBorder(cornerRadius: LayoutTokens.Toggle.handleRadius)
                    .overlay {
                        KairoHandlePill(
                            height: pillHeight,
                            isActive: isOn,
                            isHighlighted: isHovered,
                            isPressed: configuration.isPressed
                        )
                    }
                    .shadow(
                        color: ColorTokens.shadowControl,
                        radius: ShadowTokens.controlBlur,
                        y: ShadowTokens.controlOffsetY
                    )
                    .frame(width: innerHeight, height: innerHeight)
                    .kairoPressFeedback(isPressed: configuration.isPressed)
            }
            .padding(LayoutTokens.Toggle.containerInset)
            .frame(width: trackWidth, height: size.height, alignment: isOn ? .trailing : .leading)
            .background(ColorTokens.secondary)
            .clipShape(.rect(cornerRadius: LayoutTokens.Toggle.containerRadius, style: .continuous))
        }
        .opacity(isEnabled ? 1.0 : OpacityTokens.disabled)
        .contentShape(.rect)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoToggleRow") {
    @Previewable @State var enhance = true
    @Previewable @State var mute = false

    VStack(spacing: SpacingTokens.md) {
        KairoToggleRow(
            "Enhance Voice",
            subtitle: "Gentle denoise and leveling for microphone audio",
            isOn: $enhance
        )
        KairoToggleRow("Mute Microphone", isOn: $mute)
    }
    .padding(SpacingTokens.xl)
    .frame(width: LayoutTokens.Editor.sidebarContentWidth)
    .background(ColorTokens.editorCardSurface)
}
#endif
