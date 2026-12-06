import SwiftUI

/// Custom button-styled on/off switch with optional leading Kubai icon or 1:1 icon-only layout.
public struct KairoSwitch: View {
    @Binding private var isOn: Bool
    private let title: String?
    private let icon: KairoIcon?
    private let offIcon: KairoIcon?
    private let accessibilityTitle: String
    private let size: KairoButtonSize
    private let isEmbedded: Bool
    private let tooltipCommand: (any KairoCommandDescriptor)?
    private let tooltipEdge: KairoTooltipEdge

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Creates a labeled toggle switch with an optional leading Kubai icon.
    public init(
        _ title: String,
        icon: KairoIcon? = nil,
        offIcon: KairoIcon? = nil,
        isOn: Binding<Bool>,
        size: KairoButtonSize = .regular,
        isEmbedded: Bool = false
    ) {
        self.title = title
        self.icon = icon
        self.offIcon = offIcon
        self.accessibilityTitle = title
        self._isOn = isOn
        self.size = size
        self.isEmbedded = isEmbedded
        self.tooltipCommand = nil
        self.tooltipEdge = .bottom
    }

    /// Creates a 1:1 square icon-only toggle switch with an explicit VoiceOver accessibility label.
    public init(
        icon: KairoIcon,
        offIcon: KairoIcon? = nil,
        accessibilityLabel: String,
        isOn: Binding<Bool>,
        size: KairoButtonSize = .regular,
        isEmbedded: Bool = false
    ) {
        self.title = nil
        self.icon = icon
        self.offIcon = offIcon
        self.accessibilityTitle = accessibilityLabel
        self._isOn = isOn
        self.size = size
        self.isEmbedded = isEmbedded
        self.tooltipCommand = nil
        self.tooltipEdge = .bottom
    }

    /// Creates a 1:1 square icon-only toggle switch backed by a `KairoCommandDescriptor`.
    public init(
        iconOnlyCommand command: any KairoCommandDescriptor,
        isOn: Binding<Bool>,
        size: KairoButtonSize = .regular,
        isEmbedded: Bool = false,
        tooltipEdge: KairoTooltipEdge = .bottom
    ) {
        self.title = nil
        self.icon = command.icon
        self.offIcon = command.alternateIcon
        self.accessibilityTitle = command.resolvedTitle(isActive: !isOn.wrappedValue)
        self._isOn = isOn
        self.size = size
        self.isEmbedded = isEmbedded
        self.tooltipCommand = command
        self.tooltipEdge = tooltipEdge
    }

    private var isIconOnly: Bool {
        title == nil
    }

    public var body: some View {
        let button = Button(action: toggle) {
            HStack(spacing: SpacingTokens.Control.iconGap) {
                if let icon {
                    if let offIcon, offIcon != icon {
                        ZStack {
                            KairoIconView(icon, size: size.iconSize)
                                .opacity(isOn ? 1.0 : 0.0)
                            KairoIconView(offIcon, size: size.iconSize)
                                .opacity(isOn ? 0.0 : 1.0)
                        }
                        .animation(reduceMotion ? nil : AnimationTokens.colorTransition, value: isOn)
                    } else {
                        KairoIconView(icon, size: size.iconSize)
                    }
                }
                if let title {
                    Text(title)
                        .lineLimit(1)
                }
            }
        }
        .buttonStyle(KairoSwitchStyle(isOn: isOn, size: size, isIconOnly: isIconOnly, isEmbedded: isEmbedded))
        .accessibilityLabel(accessibilityTitle)
        .accessibilityValue(isOn ? "On" : "Off")

        if let tooltipCommand {
            button.kairoTooltip(for: tooltipCommand, isActive: !isOn, edge: tooltipEdge)
        } else {
            button
        }
    }

    private func toggle() {
        if reduceMotion {
            isOn.toggle()
        } else {
            withAnimation(AnimationTokens.colorTransition) {
                isOn.toggle()
            }
        }
    }
}

#if DEBUG && !KAIRO_SKIP_PREVIEWS
#Preview("KairoSwitch") {
    @Previewable @State var micOn = true
    @Previewable @State var cameraOn = false
    @Previewable @State var audioOn = true

    HStack(spacing: SpacingTokens.Control.containerItemGap) {
        KairoSwitch("Mic", icon: .mic, offIcon: .micOff, isOn: $micOn, isEmbedded: true)
        KairoSwitch("Camera", icon: .camera, offIcon: .cameraOff, isOn: $cameraOn, isEmbedded: true)
        KairoSwitch(icon: .volume2, offIcon: .volumeX, accessibilityLabel: "System Audio", isOn: $audioOn, isEmbedded: true)
    }
    .padding(SpacingTokens.Control.containerInset)
    .frame(height: LayoutTokens.Controls.regularHeight)
    .background(ColorTokens.secondary)
    .clipShape(.rect(cornerRadius: RadiusTokens.controlContainer, style: .continuous))
    .padding(SpacingTokens.xl)
}
#endif
