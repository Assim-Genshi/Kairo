import SwiftUI
import KairoDesignSystem

/// Custom transparent Project Library title bar matching `EditorTitleBarView`:
/// - Left: `Lights` traffic-light clearance + secondary `KairoButton`-styled Sort menu
/// - Center: Kairo search pill (`ProjectLibrarySearchFieldView`)
/// - Right: `Open…` secondary button + `New Recording` primary button
public struct ProjectLibraryTitleBarView: View {
    @Bindable private var model: ProjectLibraryModel
    private let isFullScreen: Bool
    private let onOpenFromDisk: () -> Void
    private let onStartNewRecording: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        model: ProjectLibraryModel,
        isFullScreen: Bool = false,
        onOpenFromDisk: @escaping () -> Void,
        onStartNewRecording: @escaping () -> Void
    ) {
        self.model = model
        self.isFullScreen = isFullScreen
        self.onOpenFromDisk = onOpenFromDisk
        self.onStartNewRecording = onStartNewRecording
    }

    private var trafficLightClearance: CGFloat {
        LayoutTokens.TrafficLights.clearance(isFullScreen: isFullScreen)
    }

    public var body: some View {
        HStack(spacing: SpacingTokens.sm) {
            // Left: Traffic light clearance + Sort menu
            HStack(spacing: SpacingTokens.sm) {
                if trafficLightClearance > 0 {
                    Color.clear
                        .frame(width: trafficLightClearance, height: 1)
                        .allowsHitTesting(false)
                }

                ProjectLibrarySortMenuView(sortOrder: $model.sortOrder)
            }

            Spacer(minLength: SpacingTokens.sm)

            // Center: Search pill
            ProjectLibrarySearchFieldView(
                query: $model.searchQuery,
                totalCount: model.projects.count
            )
            .frame(maxWidth: LayoutTokens.Editor.librarySearchMaxWidth)

            Spacer(minLength: SpacingTokens.sm)

            // Right: Open… + New Recording
            HStack(spacing: SpacingTokens.xs) {
                let openCommand = KairoCommandCatalog.command(for: .windowOpenRecording)
                let newRecordingCommand = KairoCommandCatalog.command(for: .libraryNewRecording)

                KairoButton(command: openCommand, variant: .secondary, size: .compact) {
                    onOpenFromDisk()
                }

                KairoButton(command: newRecordingCommand, variant: .primary, size: .compact) {
                    onStartNewRecording()
                }
            }
        }
        .padding(.horizontal, LayoutTokens.FloatingPanel.outerPadding)
        .frame(maxWidth: .infinity)
        .frame(height: LayoutTokens.Editor.titleBarHeight)
        .animation(reduceMotion ? nil : AnimationTokens.interactiveSpring, value: isFullScreen)
    }
}
