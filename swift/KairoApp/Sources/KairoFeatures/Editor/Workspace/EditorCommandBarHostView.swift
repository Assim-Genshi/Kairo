import SwiftUI

/// Presents `EditorCommandBarOverlayView` the instant `EditorModel.isCommandBarPresented` flips.
///
/// This tiny host is the only view that observes the presentation flag, so opening or closing the
/// Command Bar never re-evaluates `EditorWorkspaceView` (and never animates the editor underneath).
struct EditorCommandBarHostView: View {
    let model: EditorModel

    var body: some View {
        ZStack {
            if model.isCommandBarPresented {
                EditorCommandBarOverlayView(model: model)
            }
        }
    }
}
