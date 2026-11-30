import SwiftUI
import KairoDesignSystem

/// Reserved floating pill slot above the recording toolbar.
/// Prioritizes status/permission `KairoHintPill` notices; otherwise displays a `KairoMenuPill`
/// for manual display selection (Full Screen mode) or manual window selection (Window mode).
struct RecordingTargetPillView: View {
    @Bindable var model: RecordingToolbarModel

    @State private var lastBanner: CaptureHintBanner?
    @State private var lastMenuMode: CaptureSourceMode = .fullScreen

    private var showsHintBanner: Bool {
        model.hintBanner != nil
    }

    private var showsTargetMenu: Bool {
        !showsHintBanner
            && !model.isRecording
            && !model.isStarting
            && (model.sourceMode == .fullScreen || model.sourceMode == .window)
    }

    private var effectiveMenuMode: CaptureSourceMode {
        if model.sourceMode == .fullScreen || model.sourceMode == .window {
            return model.sourceMode
        }
        return lastMenuMode
    }

    private var displaySelectionBinding: Binding<UInt32> {
        Binding(
            get: { model.effectiveDisplayID },
            set: { newDisplayID in
                model.selectDisplay(newDisplayID)
            }
        )
    }

    private var windowSelectionBinding: Binding<UInt32?> {
        Binding(
            get: { model.activeWindowTarget?.id },
            set: { newWindowID in
                guard let newWindowID,
                      let window = model.availableWindows.first(where: { $0.id == newWindowID })
                else {
                    return
                }
                model.selectWindow(window)
            }
        )
    }

    var body: some View {
        let activeBanner = model.hintBanner ?? lastBanner

        ZStack {
            targetMenuPill(mode: effectiveMenuMode, isVisible: showsTargetMenu)

            hintBannerPill(activeBanner, isVisible: showsHintBanner)
        }
        .frame(height: LayoutTokens.HintPill.slotHeight)
        .onAppear {
            if model.sourceMode == .fullScreen || model.sourceMode == .window {
                lastMenuMode = model.sourceMode
            }
            if let banner = model.hintBanner {
                lastBanner = banner
            }
        }
        .onChange(of: model.hintBanner) { _, newValue in
            if let newValue {
                lastBanner = newValue
            }
        }
        .onChange(of: model.sourceMode) { _, newValue in
            if newValue == .fullScreen || newValue == .window {
                lastMenuMode = newValue
            }
        }
    }

    @ViewBuilder
    private func targetMenuPill(mode: CaptureSourceMode, isVisible: Bool) -> some View {
        switch mode {
        case .fullScreen:
            KairoMenuPill(
                model.activeDisplayLabel,
                icon: .fullscreen,
                isVisible: isVisible,
                accessibilityLabel: "Display: \(model.activeDisplayLabel)",
                onHoverChange: { hovering in
                    if hovering {
                        model.refreshDisplays()
                    }
                }
            ) {
                if model.availableDisplays.isEmpty {
                    Text("No displays available")
                } else {
                    Picker("Display", selection: displaySelectionBinding) {
                        ForEach(model.availableDisplays) { display in
                            Text(display.menuLabel).tag(display.id)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Divider()

                Button("Refresh Displays") {
                    model.refreshDisplays()
                }
            }

        case .window, .area:
            KairoMenuPill(
                model.activeWindowLabel,
                icon: .appWindowMac,
                isPlaceholder: !model.hasSelectedWindow,
                isVisible: isVisible,
                accessibilityLabel: "Window: \(model.activeWindowLabel)",
                onHoverChange: { hovering in
                    if hovering {
                        model.refreshWindows(force: false)
                    }
                }
            ) {
                Button("Pick Window on Screen…") {
                    model.openVisualWindowPicker()
                }

                Divider()

                if !model.isScreenRecordingAuthorized {
                    Text("Screen Recording permission required")
                    Button("Open Screen Recording Settings") {
                        model.openScreenRecordingSettings()
                    }
                } else if model.availableWindows.isEmpty {
                    Text("No recordable windows")
                } else {
                    Picker("Window", selection: windowSelectionBinding) {
                        ForEach(model.availableWindows) { window in
                            Text(window.pickedWindow.displayLabel)
                                .tag(Optional(window.id))
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Divider()

                Button("Refresh Windows") {
                    model.refreshWindows(force: true)
                }
            }
        }
    }

    @ViewBuilder
    private func hintBannerPill(_ banner: CaptureHintBanner?, isVisible: Bool) -> some View {
        if let banner {
            KairoHintPill(
                banner.message,
                icon: banner.icon,
                tone: banner.tone,
                action: banner.action.map { kind in
                    KairoHintPillAction(title: kind.buttonTitle) {
                        model.performHintAction(kind)
                    }
                },
                onDismiss: model.dismissHint,
                isVisible: isVisible
            )
        } else {
            KairoHintPill(" ", isVisible: false)
        }
    }
}
