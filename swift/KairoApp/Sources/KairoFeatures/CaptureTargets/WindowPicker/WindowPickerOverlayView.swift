import SwiftUI
import KairoDesignSystem

/// Per-display transparent SwiftUI overlay allowing visual hover and click selection of any window.
public struct WindowPickerOverlayView: View {
    public let displayID: UInt32
    @Bindable public var model: WindowPickerModel
    public let onSelect: (PickedWindow) -> Void
    public let onCancel: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        displayID: UInt32,
        model: WindowPickerModel,
        onSelect: @escaping (PickedWindow) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.displayID = displayID
        self.model = model
        self.onSelect = onSelect
        self.onCancel = onCancel
    }

    public var body: some View {
        let displayWindows = model.windows(on: displayID)
        let hovered = model.hoveredWindow(on: displayID)

        ZStack(alignment: .topLeading) {
            DimCutoutShape(
                cutout: hovered?.rect,
                cornerRadius: LayoutTokens.Picker.windowOutlineRadius
            )
            .fill(ColorTokens.pickerDim, style: FillStyle(eoFill: true))
            .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: hovered?.rect)

            ForEach(displayWindows.reversed()) { candidate in
                if candidate.id != hovered?.id {
                    RoundedRectangle(cornerRadius: LayoutTokens.Picker.windowOutlineRadius, style: .continuous)
                        .strokeBorder(ColorTokens.pickerOutline, lineWidth: BorderTokens.hairlineBorder)
                        .frame(width: candidate.rect.width, height: candidate.rect.height)
                        .position(x: candidate.rect.midX, y: candidate.rect.midY)
                        .allowsHitTesting(false)
                }
            }

            if let hovered {
                WindowPickerHighlightView(window: hovered)
                    .animation(reduceMotion ? nil : AnimationTokens.fastAnimation, value: hovered.id)
            }

            ZStack {
                VStack {
                    KairoHintPill(
                        "Click a window to select it · Esc to cancel",
                        icon: .appWindowMac
                    )
                    .padding(.top, LayoutTokens.Picker.hintTopOffset)

                    Spacer()
                }

                KairoHintPill(
                    "No recordable windows on this display",
                    icon: .monitor,
                    isVisible: !model.isLoading && displayWindows.isEmpty
                )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onContinuousHover(coordinateSpace: .local) { phase in
            switch phase {
            case .active(let location):
                model.updateHover(at: location, onDisplay: displayID)
            case .ended:
                model.updateHover(at: nil, onDisplay: displayID)
            }
        }
        .gesture(
            SpatialTapGesture(coordinateSpace: .local)
                .onEnded { value in
                    if let picked = model.selectWindow(at: value.location, onDisplay: displayID) {
                        onSelect(picked)
                    }
                }
        )
        .onExitCommand(perform: onCancel)
        .accessibilityLabel("Window Picker")
    }
}
