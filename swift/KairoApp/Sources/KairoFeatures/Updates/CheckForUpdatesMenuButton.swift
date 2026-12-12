import SwiftUI

/// App-menu button that observes `UpdateSettingsModel.canCheckForUpdates` and triggers update checks.
public struct CheckForUpdatesMenuButton: View {
    private let command: KairoCommand
    private let updateModel: UpdateSettingsModel

    public init(command: KairoCommand, updateModel: UpdateSettingsModel) {
        self.command = command
        self.updateModel = updateModel
    }

    public var body: some View {
        Button(command.resolvedMenuTitle()) {
            KairoCommandDispatcher.shared.dispatch(.appCheckForUpdates)
        }
        .disabled(!updateModel.canCheckForUpdates)
    }
}
