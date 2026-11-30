import AppKit
import SwiftUI
import KairoDesignSystem

/// Creates, reuses, and dismisses one `PickerOverlayWindow` per connected `NSScreen`,
/// refreshing overlays dynamically if displays are connected, disconnected, or resized.
@MainActor
public final class PickerOverlayController: PickerOverlayPresenting {
    private enum ActivePresentation {
        case window(
            model: WindowPickerModel,
            onSelect: (PickedWindow) -> Void,
            onCancel: () -> Void
        )
        case area(
            model: AreaSelectionModel,
            onConfirm: (AreaSelection) -> Void,
            onCancel: () -> Void
        )
    }

    private let themeModel: ThemeSettingsModel
    private var windowsByDisplay: [UInt32: PickerOverlayWindow] = [:]
    private var keyMonitor: Any?
    nonisolated(unsafe) private var screenObserver: NSObjectProtocol?
    private var activePresentation: ActivePresentation?

    public init(themeModel: ThemeSettingsModel) {
        self.themeModel = themeModel
    }

    deinit {
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
    }

    public func showWindowPicker(
        model: WindowPickerModel,
        onSelect: @escaping (PickedWindow) -> Void,
        onCancel: @escaping () -> Void
    ) {
        activePresentation = .window(model: model, onSelect: onSelect, onCancel: onCancel)
        installScreenObserver()
        rebuildActivePresentation()
    }

    public func showAreaPicker(
        model: AreaSelectionModel,
        onConfirm: @escaping (AreaSelection) -> Void,
        onCancel: @escaping () -> Void
    ) {
        activePresentation = .area(model: model, onConfirm: onConfirm, onCancel: onCancel)
        installScreenObserver()
        rebuildActivePresentation()
    }

    public func dismissOverlays() {
        activePresentation = nil
        removeScreenObserver()
        removeKeyMonitor()
        for window in windowsByDisplay.values {
            window.onEscape = nil
            window.onReturn = nil
            window.orderOut(nil)
            window.contentView = nil
        }
        windowsByDisplay.removeAll()
    }

    private func rebuildActivePresentation() {
        guard let activePresentation else { return }
        ensureWindowsForAllScreens()

        switch activePresentation {
        case .window(let model, let onSelect, let onCancel):
            installKeyMonitor(onEscape: onCancel, onReturn: nil)
            for (displayID, window) in windowsByDisplay {
                window.onEscape = onCancel
                window.onReturn = nil
                let root = WindowPickerOverlayRootView(
                    displayID: displayID,
                    model: model,
                    themeModel: themeModel,
                    onSelect: onSelect,
                    onCancel: onCancel
                )
                window.contentView = FirstMouseHostingView(rootView: root)
            }
            presentWindows(preferredDisplayID: nil)

        case .area(let model, let onConfirm, let onCancel):
            let confirmIfReady: () -> Void = { [weak model] in
                if let selection = model?.confirmedSelection() {
                    onConfirm(selection)
                }
            }
            installKeyMonitor(onEscape: onCancel, onReturn: confirmIfReady)
            for (displayID, window) in windowsByDisplay {
                window.onEscape = onCancel
                window.onReturn = confirmIfReady
                let root = AreaPickerOverlayRootView(
                    displayID: displayID,
                    model: model,
                    themeModel: themeModel,
                    onConfirm: onConfirm,
                    onCancel: onCancel
                )
                window.contentView = FirstMouseHostingView(rootView: root)
            }
            presentWindows(preferredDisplayID: model.activeDisplayID)
        }
    }

    private func ensureWindowsForAllScreens() {
        var activeDisplayIDs: Set<UInt32> = []
        for screen in NSScreen.screens {
            guard let displayID = DisplayService.displayID(for: screen) else { continue }
            activeDisplayIDs.insert(displayID)
            if let existing = windowsByDisplay[displayID] {
                existing.setFrame(screen.frame, display: true)
            } else {
                let window = PickerOverlayWindow(frame: screen.frame)
                windowsByDisplay[displayID] = window
            }
        }
        for staleID in windowsByDisplay.keys where !activeDisplayIDs.contains(staleID) {
            windowsByDisplay[staleID]?.orderOut(nil)
            windowsByDisplay.removeValue(forKey: staleID)
        }
    }

    private func presentWindows(preferredDisplayID: UInt32?) {
        let keyDisplayID = preferredDisplayID.flatMap { windowsByDisplay[$0] != nil ? $0 : nil }
            ?? DisplayService.screenUnderPointer().flatMap(DisplayService.displayID(for:))
        NSApp.activate(ignoringOtherApps: true)
        for (displayID, window) in windowsByDisplay {
            if displayID == keyDisplayID {
                window.makeKeyAndOrderFront(nil)
            } else {
                window.orderFrontRegardless()
            }
        }
        if keyDisplayID == nil, let first = windowsByDisplay.values.first {
            first.makeKeyAndOrderFront(nil)
        }
    }

    private func installScreenObserver() {
        guard screenObserver == nil else { return }
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.rebuildActivePresentation()
            }
        }
    }

    private func removeScreenObserver() {
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
            self.screenObserver = nil
        }
    }

    private func installKeyMonitor(onEscape: @escaping () -> Void, onReturn: (() -> Void)?) {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            switch event.keyCode {
            case 53:
                onEscape()
                return nil
            case 36, 76:
                if let onReturn {
                    onReturn()
                    return nil
                }
                return event
            default:
                return event
            }
        }
    }

    private func removeKeyMonitor() {
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
    }
}
