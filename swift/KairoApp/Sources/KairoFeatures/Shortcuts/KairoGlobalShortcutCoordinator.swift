import Foundation
import KeyboardShortcuts

/// Registers system-wide global hotkey listeners (only for commands designed to work globally
/// across apps, such as toggling the recording toolbar or recording controls).
@MainActor
public final class KairoGlobalShortcutCoordinator {
    private var isStarted = false

    public init() {}

    public func start(
        dispatcher: KairoCommandDispatcher? = nil,
        onToggleRecording: @escaping @MainActor () -> Void,
        onToggleRecordingPause: @escaping @MainActor () -> Void
    ) {
        guard !isStarted else { return }
        isStarted = true
        let resolvedDispatcher = dispatcher ?? .shared

        KeyboardShortcuts.onKeyUp(for: .appToggleToolbar) {
            Task { @MainActor in
                resolvedDispatcher.dispatch(.appToggleToolbar)
            }
        }

        KeyboardShortcuts.onKeyUp(for: .recordingToggle) {
            Task { @MainActor in
                onToggleRecording()
            }
        }

        KeyboardShortcuts.onKeyUp(for: .recordingTogglePause) {
            Task { @MainActor in
                onToggleRecordingPause()
            }
        }
    }
}
