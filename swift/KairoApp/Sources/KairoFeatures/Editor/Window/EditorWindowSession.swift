import Observation

/// Observable session state owned by an `EditorWindowController`, allowing the window
/// to switch its active `EditorModel` in place and track full-screen transitions cleanly.
@Observable
@MainActor
final class EditorWindowSession {
    var model: EditorModel
    var isFullScreen: Bool

    init(model: EditorModel, isFullScreen: Bool = false) {
        self.model = model
        self.isFullScreen = isFullScreen
    }
}
