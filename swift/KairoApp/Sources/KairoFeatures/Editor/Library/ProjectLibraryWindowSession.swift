import Observation

/// Observable window presentation state owned by `ProjectLibraryWindowController`,
/// allowing the custom title bar to collapse traffic-light clearance in full screen.
@Observable
@MainActor
final class ProjectLibraryWindowSession {
    var isFullScreen: Bool

    init(isFullScreen: Bool = false) {
        self.isFullScreen = isFullScreen
    }
}
