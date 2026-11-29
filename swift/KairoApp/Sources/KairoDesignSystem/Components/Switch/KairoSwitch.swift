import SwiftUI

/// Custom button-styled on/off switch with optional leading Kubai icon or 1:1 icon-only layout.
public struct KairoSwitch: View {
    @Binding private var isOn: Bool
    private let title: String?
    private let icon: KairoIcon?
    private let offIcon: KairoIcon?
    private let accessibilityTitle: String
    private let size: KairoButtonSize

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Creates a labeled toggle switch with an optional leading Kubai icon.
    public init(
        _ title: String,
        icon: KairoIcon? = nil,
        offIcon: KairoIcon? = nil,
        isOn: Binding<Bool>,
        size: KairoButtonSize = .regular
    ) {
        self.title = title
        self.icon = icon
        self.offIcon = offIcon
        self.accessibilityTitle = title
        self._isOn = isOn
        self.size = size
    }

    /// Creates a 1:1 square icon-only toggle switch with an explicit VoiceOver accessibility label.
    public init(
        icon: KairoIcon,
        offIcon: KairoIcon? = nil,
        accessibilityLabel: String,
        isOn: Binding<Bool>,
        size: KairoButtonSize = .regular
    ) {
        self.title = nil
        self.icon = icon
        self.offIcon = offIcon
        self.accessibilityTitle = accessibilityLabel
        self._isOn = isOn
        self.size = size
    }

    private var isIconOnly: Bool {
        title == nil
    }

    private var displayedIcon: KairoIcon? {
        isOn ? icon : (offIcon ?? icon)
    }

    public var body: some View {
        Button(action: toggle) {
            HStack(spacing: SpacingTokens.iconGap) {
                if let displayedIcon {
                    KairoIconView(displayedIcon, size: size.iconSize)
                }
                if let title {
                    Text(title)
                        .lineLimit(1)
                }
            }
        }
        .buttonStyle(KairoSwitchStyle(isOn: isOn, size: size, isIconOnly: isIconOnly))
        .accessibilityLabel(accessibilityTitle)
        .accessibilityValue(isOn ? "On" : "Off")
    }

    private func toggle() {
        if reduceMotion {
            isOn.toggle()
        } else {
            withAnimation(MotionTokens.interactiveSpring) {
                isOn.toggle()
            }
        }
    }
}

#Preview("KairoSwitch") {
    @Previewable @State var micOn = true
    @Previewable @State var cameraOn = false
    @Previewable @State var audioOn = true

    HStack(spacing: SpacingTokens.sm) {
        KairoSwitch("Mic", icon: .mic, offIcon: .micOff, isOn: $micOn)
        KairoSwitch("Camera", icon: .camera, offIcon: .cameraOff, isOn: $cameraOn)
        KairoSwitch(icon: .volume2, offIcon: .volumeX, accessibilityLabel: "System Audio", isOn: $audioOn)
    }
    .padding(SpacingTokens.md)
    .background(ColorTokens.secondary)
    .clipShape(.rect(cornerRadius: RadiusTokens.toolbar))
    .padding(SpacingTokens.xl)
}
